import express from 'express';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, safeJsonParse, sanitizeUser } from '../middleware/auth.js';
import { sendToUser } from '../ws.js';

const router = express.Router();

function getExcludedUserIds(userId) {
  const blocked = db
    .prepare('SELECT blocked_id as id FROM blocks WHERE blocker_id = ? UNION SELECT blocker_id as id FROM blocks WHERE blocked_id = ?')
    .all(userId, userId)
    .map((r) => r.id);

  return new Set([userId, ...blocked]);
}

function getSwipedIds(userId) {
  return new Set(
    db.prepare('SELECT target_id FROM swipes WHERE swiper_id = ?').all(userId).map((r) => r.target_id)
  );
}

router.get('/daily-pick', authMiddleware, (req, res) => {
  const excluded = getExcludedUserIds(req.user.id);
  const swiped = getSwipedIds(req.user.id);

  const candidates = db
    .prepare('SELECT * FROM users WHERE onboarding_complete = 1 AND profile_visible = 1')
    .all()
    .filter((u) => !excluded.has(u.id) && !swiped.has(u.id));

  if (candidates.length === 0) {
    return res.json({ pick: null });
  }

  const userInterests = new Set(safeJsonParse(req.user.interests, []));
  candidates.sort((a, b) => {
    const aOverlap = safeJsonParse(a.interests, []).filter((i) => userInterests.has(i)).length;
    const bOverlap = safeJsonParse(b.interests, []).filter((i) => userInterests.has(i)).length;
    return bOverlap - aOverlap;
  });

  res.json({ pick: sanitizeUser(candidates[0]) });
});

router.get('/explore', authMiddleware, (req, res) => {
  const category = String(req.query.category || 'for_you');
  const q = String(req.query.q || '').trim().toLowerCase();

  const excluded = getExcludedUserIds(req.user.id);
  const matchedIds = new Set(
    db
      .prepare('SELECT user1_id, user2_id FROM matches WHERE user1_id = ? OR user2_id = ?')
      .all(req.user.id, req.user.id)
      .flatMap((m) => [m.user1_id, m.user2_id])
  );

  const minAge = req.user.filter_min_age ?? 18;
  const maxAge = req.user.filter_max_age ?? 80;
  const maxDist = req.user.filter_max_distance ?? 50;
  const filterInterests = safeJsonParse(req.user.filter_interests, []);

  let users = db
    .prepare('SELECT * FROM users WHERE onboarding_complete = 1 AND profile_visible = 1')
    .all()
    .filter((u) => !excluded.has(u.id) && !matchedIds.has(u.id))
    .filter((u) => (u.age ?? 25) >= minAge && (u.age ?? 25) <= maxAge)
    .filter((u) => (u.distance_miles ?? 2) <= maxDist);

  if (filterInterests.length > 0) {
    users = users.filter((u) => {
      const ints = safeJsonParse(u.interests, []);
      return ints.some((i) => filterInterests.includes(i));
    });
  }

  if (category === 'nearby') {
    users.sort((a, b) => (a.distance_miles ?? 2) - (b.distance_miles ?? 2));
  } else if (category === 'creative') {
    const creativeTags = new Set(['Film photos', 'Indie films', 'Museums', 'Live music', 'Books']);
    users = users.filter((u) => safeJsonParse(u.interests, []).some((i) => creativeTags.has(i)));
  } else if (category === 'outdoors') {
    const outdoorTags = new Set(['Hiking', 'Long walks', 'Weekend trips']);
    users = users.filter((u) => safeJsonParse(u.interests, []).some((i) => outdoorTags.has(i)));
  }

  if (q) {
    users = users.filter((u) => {
      const ints = safeJsonParse(u.interests, []).join(' ').toLowerCase();
      return (
        u.first_name.toLowerCase().includes(q) ||
        (u.city || '').toLowerCase().includes(q) ||
        ints.includes(q)
      );
    });
  }

  res.json({ profiles: users.map((u) => sanitizeUser(u)) });
});

router.get('/likes', authMiddleware, (req, res) => {
  const excluded = getExcludedUserIds(req.user.id);
  const matchedIds = new Set(
    db
      .prepare('SELECT user1_id, user2_id FROM matches WHERE user1_id = ? OR user2_id = ?')
      .all(req.user.id, req.user.id)
      .flatMap((m) => [m.user1_id, m.user2_id])
  );

  const receivedRows = db
    .prepare(
      `SELECT u.* FROM swipes s JOIN users u ON u.id = s.swiper_id
       WHERE s.target_id = ? AND s.action = 'like' ORDER BY s.created_at DESC`
    )
    .all(req.user.id)
    .filter((u) => !excluded.has(u.id) && !matchedIds.has(u.id));

  const sentRows = db
    .prepare(
      `SELECT u.* FROM swipes s JOIN users u ON u.id = s.target_id
       WHERE s.swiper_id = ? AND s.action = 'like' ORDER BY s.created_at DESC`
    )
    .all(req.user.id)
    .filter((u) => !excluded.has(u.id) && !matchedIds.has(u.id));

  res.json({
    received: receivedRows.map((u) => sanitizeUser(u)),
    sent: sentRows.map((u) => sanitizeUser(u)),
  });
});

router.post('/swipe', authMiddleware, (req, res) => {
  const { targetUserId, action } = req.body || {};
  if (!targetUserId || !['like', 'pass'].includes(action)) {
    return res.status(400).json({ error: 'Valid targetUserId and action (like/pass) required' });
  }
  if (targetUserId === req.user.id) {
    return res.status(400).json({ error: 'Cannot swipe on yourself' });
  }

  const targetUser = db.prepare('SELECT * FROM users WHERE id = ?').get(targetUserId);
  if (!targetUser) {
    return res.status(404).json({ error: 'Profile not found' });
  }

  db.prepare(
    `INSERT INTO swipes (id, swiper_id, target_id, action) VALUES (?, ?, ?, ?)
     ON CONFLICT(swiper_id, target_id) DO UPDATE SET action = excluded.action, created_at = datetime('now')`
  ).run(uuidv4(), req.user.id, targetUserId, action);

  if (action === 'pass') {
    return res.json({ matched: false });
  }

  // Check for mutual like
  const reciprocal = db
    .prepare("SELECT id FROM swipes WHERE swiper_id = ? AND target_id = ? AND action = 'like'")
    .get(targetUserId, req.user.id);

  if (!reciprocal) {
    // Notify target user if enabled
    if (targetUser.notify_matches) {
      const notifId = uuidv4();
      db.prepare(
        `INSERT INTO notifications (id, user_id, type, title, body, data) VALUES (?, ?, 'like', ?, ?, ?)`
      ).run(
        notifId,
        targetUserId,
        'Someone new likes you',
        `${req.user.first_name} liked your profile.`,
        JSON.stringify({ userId: req.user.id })
      );
      sendToUser(targetUserId, {
        type: 'notification:new',
        notification: { id: notifId, type: 'like', title: 'Someone new likes you', body: `${req.user.first_name} liked your profile.` },
      });
    }
    return res.json({ matched: false });
  }

  const [u1, u2] = [req.user.id, targetUserId].sort();
  let match = db.prepare('SELECT * FROM matches WHERE user1_id = ? AND user2_id = ?').get(u1, u2);
  if (!match) {
    const matchId = uuidv4();
    db.prepare('INSERT INTO matches (id, user1_id, user2_id) VALUES (?, ?, ?)').run(matchId, u1, u2);
    match = db.prepare('SELECT * FROM matches WHERE id = ?').get(matchId);

    const notifA = uuidv4();
    const notifB = uuidv4();
    db.prepare(
      `INSERT INTO notifications (id, user_id, type, title, body, data) VALUES (?, ?, 'match', ?, ?, ?)`
    ).run(notifA, req.user.id, `It’s a match with ${targetUser.first_name}`, 'Say hello and see where it goes.', JSON.stringify({ matchId }));

    db.prepare(
      `INSERT INTO notifications (id, user_id, type, title, body, data) VALUES (?, ?, 'match', ?, ?, ?)`
    ).run(notifB, targetUserId, `It’s a match with ${req.user.first_name}`, 'Say hello and see where it goes.', JSON.stringify({ matchId }));

    sendToUser(targetUserId, {
      type: 'match:new',
      matchId,
      user: sanitizeUser(req.user),
    });
  }

  res.json({
    matched: true,
    matchId: match.id,
    matchedUser: sanitizeUser(targetUser),
  });
});

export default router;
