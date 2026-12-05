import jwt from 'jsonwebtoken';
import { db } from '../db.js';

const JWT_SECRET = process.env.JWT_SECRET || 'date2-local-dev-jwt-secret-2026';

export function signToken(userId) {
  return jwt.sign({ sub: userId }, JWT_SECRET, { expiresIn: '30d' });
}

export function verifyToken(token) {
  return jwt.verify(token, JWT_SECRET);
}

export function authMiddleware(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) {
    return res.status(401).json({ error: 'Authentication required' });
  }
  try {
    const payload = verifyToken(token);
    const user = db.prepare('SELECT * FROM users WHERE id = ?').get(payload.sub);
    if (!user) {
      return res.status(401).json({ error: 'Account not found' });
    }
    req.user = user;
    next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired session' });
  }
}

export function sanitizeUser(row, { includePrivate = false } = {}) {
  if (!row) return null;
  const photos = safeJsonParse(row.photos, []);
  const interests = safeJsonParse(row.interests, []);
  const filterInterests = safeJsonParse(row.filter_interests, []);

  const publicProfile = {
    id: row.id,
    firstName: row.first_name,
    age: row.age,
    city: row.city,
    pronouns: row.pronouns || '',
    promptQuestion: row.prompt_question || 'A perfect Sunday',
    promptAnswer: row.prompt_answer || '',
    interests,
    photos,
    kycStatus: row.kyc_status || 'unverified',
    distanceMiles: row.distance_miles ?? 2,
  };

  if (!includePrivate) return publicProfile;

  return {
    ...publicProfile,
    email: row.email,
    dateOfBirth: row.date_of_birth,
    onboardingComplete: Boolean(row.onboarding_complete),
    emailVerified: Boolean(row.email_verified),
    profileVisible: Boolean(row.profile_visible),
    notifyMatches: Boolean(row.notify_matches),
    notifyMessages: Boolean(row.notify_messages),
    filterMinAge: row.filter_min_age ?? 21,
    filterMaxAge: row.filter_max_age ?? 38,
    filterMaxDistance: row.filter_max_distance ?? 25,
    filterInterests,
    subscriptionStatus: row.subscription_status || 'none',
    subscriptionPlan: row.subscription_plan || '',
    subscriptionExpiresAt: row.subscription_expires_at || null,
    hasActiveSubscription: row.subscription_status === 'active',
  };
}

export function safeJsonParse(str, fallback) {
  try {
    return JSON.parse(str);
  } catch {
    return fallback;
  }
}
