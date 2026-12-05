import express from 'express';
import bcrypt from 'bcryptjs';
import crypto from 'node:crypto';
import { z } from 'zod';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, sanitizeUser, signToken } from '../middleware/auth.js';
import { sendTransactionalEmail } from '../services/email.js';

const router = express.Router();

const registerSchema = z.object({
  firstName: z.string().trim().min(1, 'First name is required').max(40),
  username: z
    .string()
    .trim()
    .toLowerCase()
    .regex(/^[a-z0-9_]{3,24}$/, 'Username must be 3-24 letters, numbers, or underscores')
    .optional(),
  email: z.string().trim().email('Enter a valid email address').toLowerCase(),
  password: z.string().min(8, 'Password must be at least 8 characters').max(128),
});

const loginSchema = z.object({
  email: z.string().trim().min(1, 'Email or username is required').toLowerCase(),
  password: z.string().min(1, 'Password is required'),
});

function createOtp(userId, email, purpose) {
  const code = String(crypto.randomInt(100000, 999999));
  const codeHash = bcrypt.hashSync(code, 8);
  const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();
  db.prepare(
    `INSERT INTO email_otps (id, user_id, email, code_hash, purpose, expires_at) VALUES (?, ?, ?, ?, ?, ?)`
  ).run(uuidv4(), userId, email, codeHash, purpose, expiresAt);
  return code;
}

router.get('/check-username', (req, res) => {
  const username = String(req.query.username || '').trim().toLowerCase();
  if (!/^[a-z0-9_]{3,24}$/.test(username)) {
    return res.json({ available: false, reason: 'Use 3-24 letters, numbers, or _' });
  }
  const existing = db.prepare('SELECT id FROM users WHERE username = ?').get(username);
  res.json({ available: !existing });
});

router.post('/register', async (req, res) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({ error: parsed.error.issues[0].message });
  }

  const { firstName, email, password } = parsed.data;
  const username = parsed.data.username || email.split('@')[0].replace(/[^a-z0-9_]/g, '_').slice(0, 20);
  const existing = db.prepare('SELECT id FROM users WHERE email = ?').get(email);
  if (existing) {
    return res.status(409).json({ error: 'An account with this email already exists' });
  }
  const existingUser = db.prepare('SELECT id FROM users WHERE username = ?').get(username);
  if (existingUser) {
    return res.status(409).json({ error: 'This username is already taken' });
  }

  const id = uuidv4();
  const passwordHash = bcrypt.hashSync(password, 10);
  db.prepare(
    `INSERT INTO users (id, username, email, password_hash, first_name, onboarding_complete, email_verified, onboarding_step) VALUES (?, ?, ?, ?, ?, 0, 0, 1)`
  ).run(id, username, email, passwordHash, firstName);

  const code = createOtp(id, email, 'verify_email');
  const emailResult = await sendTransactionalEmail({
    to: email,
    subject: 'Verify your Date² email',
    text: `Your Date² verification code is ${code}. It expires in 10 minutes.`,
  });

  const user = db.prepare('SELECT * FROM users WHERE id = ?').get(id);
  const token = signToken(id);

  res.status(201).json({
    token,
    user: sanitizeUser(user, { includePrivate: true }),
    emailDelivery: emailResult,
  });
});

router.post('/login', (req, res) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({ error: parsed.error.issues[0].message });
  }

  const { email: identifier, password } = parsed.data;
  const user = db.prepare('SELECT * FROM users WHERE email = ? OR username = ?').get(identifier, identifier);
  if (!user || !bcrypt.compareSync(password, user.password_hash)) {
    return res.status(401).json({ error: 'Invalid email or password' });
  }

  const token = signToken(user.id);
  res.json({
    token,
    user: sanitizeUser(user, { includePrivate: true }),
  });
});

router.get('/me', authMiddleware, (req, res) => {
  const unreadNotifications = db
    .prepare('SELECT COUNT(*) as count FROM notifications WHERE user_id = ? AND is_read = 0')
    .get(req.user.id).count;

  res.json({
    user: sanitizeUser(req.user, { includePrivate: true }),
    unreadNotifications,
  });
});

router.post('/send-otp', authMiddleware, async (req, res) => {
  const code = createOtp(req.user.id, req.user.email, 'verify_email');
  const emailResult = await sendTransactionalEmail({
    to: req.user.email,
    subject: 'Your Date² verification code',
    text: `Your Date² verification code is ${code}. It expires in 10 minutes.`,
  });

  if (!emailResult.delivered) {
    return res.status(503).json({
      error: emailResult.message,
      reason: emailResult.reason,
    });
  }

  res.json({ sent: true });
});

router.post('/verify-otp', authMiddleware, (req, res) => {
  const code = String(req.body?.code || '').trim();
  if (!/^\d{6}$/.test(code)) {
    return res.status(400).json({ error: 'Enter the 6-digit verification code' });
  }

  const otp = db
    .prepare(
      `SELECT * FROM email_otps WHERE user_id = ? AND purpose = 'verify_email' AND used = 0 ORDER BY created_at DESC LIMIT 1`
    )
    .get(req.user.id);

  if (!otp) {
    return res.status(400).json({ error: 'No active verification code found. Request a new code.' });
  }
  if (new Date(otp.expires_at) < new Date()) {
    return res.status(400).json({ error: 'Verification code expired. Request a new code.' });
  }
  if (otp.attempts >= 5) {
    return res.status(429).json({ error: 'Too many incorrect attempts. Request a new code.' });
  }

  if (!bcrypt.compareSync(code, otp.code_hash)) {
    db.prepare('UPDATE email_otps SET attempts = attempts + 1 WHERE id = ?').run(otp.id);
    return res.status(400).json({ error: 'Incorrect verification code' });
  }

  db.prepare('UPDATE email_otps SET used = 1 WHERE id = ?').run(otp.id);
  db.prepare("UPDATE users SET email_verified = 1, updated_at = datetime('now') WHERE id = ?").run(req.user.id);

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ verified: true, user: sanitizeUser(updated, { includePrivate: true }) });
});

router.post('/forgot-password', async (req, res) => {
  const email = String(req.body?.email || '').trim().toLowerCase();
  if (!email) {
    return res.status(400).json({ error: 'Email is required' });
  }

  const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
  let emailDelivery = { delivered: true };

  if (user) {
    const code = createOtp(user.id, user.email, 'reset_password');
    emailDelivery = await sendTransactionalEmail({
      to: user.email,
      subject: 'Reset your Date² password',
      text: `Your Date² password reset code is ${code}. It expires in 10 minutes.`,
    });
  }

  res.json({
    message: 'If an account exists for that email, a reset code has been sent.',
    emailDelivery,
  });
});

router.post('/reset-password', (req, res) => {
  const email = String(req.body?.email || '').trim().toLowerCase();
  const code = String(req.body?.code || '').trim();
  const newPassword = String(req.body?.newPassword || '');

  if (!email || !/^\d{6}$/.test(code) || newPassword.length < 8) {
    return res.status(400).json({ error: 'Valid email, 6-digit code, and 8+ character password are required' });
  }

  const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email);
  if (!user) {
    return res.status(400).json({ error: 'Invalid reset code or email' });
  }

  const otp = db
    .prepare(
      `SELECT * FROM email_otps WHERE user_id = ? AND purpose = 'reset_password' AND used = 0 ORDER BY created_at DESC LIMIT 1`
    )
    .get(user.id);

  if (!otp || new Date(otp.expires_at) < new Date() || otp.attempts >= 5 || !bcrypt.compareSync(code, otp.code_hash)) {
    if (otp) db.prepare('UPDATE email_otps SET attempts = attempts + 1 WHERE id = ?').run(otp.id);
    return res.status(400).json({ error: 'Invalid or expired reset code' });
  }

  const passwordHash = bcrypt.hashSync(newPassword, 10);
  db.prepare('UPDATE email_otps SET used = 1 WHERE id = ?').run(otp.id);
  db.prepare("UPDATE users SET password_hash = ?, updated_at = datetime('now') WHERE id = ?").run(passwordHash, user.id);

  res.json({ reset: true });
});

export default router;
