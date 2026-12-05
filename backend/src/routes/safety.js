import express from 'express';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, safeJsonParse, sanitizeUser } from '../middleware/auth.js';

const router = express.Router();

router.get('/blocked', authMiddleware, (req, res) => {
  const rows = db
    .prepare(
      `SELECT u.* FROM blocks b JOIN users u ON u.id = b.blocked_id
       WHERE b.blocker_id = ? ORDER BY b.created_at DESC`
    )
    .all(req.user.id);

  res.json({ blockedUsers: rows.map((u) => sanitizeUser(u)) });
});

router.post('/block', authMiddleware, (req, res) => {
  const { targetUserId } = req.body || {};
  if (!targetUserId || targetUserId === req.user.id) {
    return res.status(400).json({ error: 'Valid targetUserId required' });
  }

  db.prepare('INSERT OR IGNORE INTO blocks (id, blocker_id, blocked_id) VALUES (?, ?, ?)').run(
    uuidv4(),
    req.user.id,
    targetUserId
  );

  res.json({ blocked: true });
});

router.delete('/block/:targetUserId', authMiddleware, (req, res) => {
  db.prepare('DELETE FROM blocks WHERE blocker_id = ? AND blocked_id = ?').run(
    req.user.id,
    req.params.targetUserId
  );
  res.json({ unblocked: true });
});

router.post('/report', authMiddleware, (req, res) => {
  const { targetUserId, reason, details } = req.body || {};
  if (!targetUserId || !reason) {
    return res.status(400).json({ error: 'targetUserId and reason are required' });
  }

  db.prepare('INSERT INTO reports (id, reporter_id, reported_id, reason, details) VALUES (?, ?, ?, ?, ?)').run(
    uuidv4(),
    req.user.id,
    targetUserId,
    String(reason),
    String(details || '').slice(0, 1000)
  );

  res.status(201).json({ reported: true });
});

router.get('/notifications', authMiddleware, (req, res) => {
  const rows = db
    .prepare('SELECT * FROM notifications WHERE user_id = ? ORDER BY created_at DESC LIMIT 50')
    .all(req.user.id)
    .map((n) => ({
      id: n.id,
      type: n.type,
      title: n.title,
      body: n.body,
      data: safeJsonParse(n.data, {}),
      isRead: Boolean(n.is_read),
      createdAt: n.created_at,
    }));

  res.json({ notifications: rows });
});

router.post('/notifications/read-all', authMiddleware, (req, res) => {
  db.prepare('UPDATE notifications SET is_read = 1 WHERE user_id = ?').run(req.user.id);
  res.json({ ok: true });
});

export default router;
