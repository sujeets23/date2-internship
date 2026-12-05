import express from 'express';
import multer from 'multer';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, safeJsonParse, sanitizeUser } from '../middleware/auth.js';
import { generateDatePlan, generateWingmanSuggestions } from '../services/ai.js';
import { sendToUser } from '../ws.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const uploadsDir = path.join(__dirname, '..', '..', 'uploads');

const voiceStorage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadsDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname || '.m4a') || '.m4a';
    cb(null, `voice_${uuidv4()}${ext}`);
  },
});

const uploadVoice = multer({
  storage: voiceStorage,
  limits: { fileSize: 12 * 1024 * 1024 },
});

const router = express.Router();

function getAuthorizedMatch(matchId, userId) {
  const match = db.prepare('SELECT * FROM matches WHERE id = ?').get(matchId);
  if (!match) return null;
  if (match.user1_id !== userId && match.user2_id !== userId) return null;
  const otherId = match.user1_id === userId ? match.user2_id : match.user1_id;
  const blocked = db
    .prepare('SELECT 1 FROM blocks WHERE (blocker_id = ? AND blocked_id = ?) OR (blocker_id = ? AND blocked_id = ?)')
    .get(userId, otherId, otherId, userId);
  if (blocked) return null;
  const otherUser = db.prepare('SELECT * FROM users WHERE id = ?').get(otherId);
  return { match, otherUser };
}

router.get('/', authMiddleware, (req, res) => {
  const matches = db
    .prepare('SELECT * FROM matches WHERE user1_id = ? OR user2_id = ? ORDER BY created_at DESC')
    .all(req.user.id, req.user.id);

  const newMatches = [];
  const conversations = [];
  let totalUnread = 0;

  for (const m of matches) {
    const otherId = m.user1_id === req.user.id ? m.user2_id : m.user1_id;
    const blocked = db
      .prepare('SELECT 1 FROM blocks WHERE (blocker_id = ? AND blocked_id = ?) OR (blocker_id = ? AND blocked_id = ?)')
      .get(req.user.id, otherId, otherId, req.user.id);
    if (blocked) continue;

    const otherRow = db.prepare('SELECT * FROM users WHERE id = ?').get(otherId);
    if (!otherRow) continue;

    const lastMsg = db
      .prepare('SELECT * FROM messages WHERE match_id = ? ORDER BY created_at DESC LIMIT 1')
      .get(m.id);

    const unreadCount = db
      .prepare('SELECT COUNT(*) as count FROM messages WHERE match_id = ? AND sender_id != ? AND read_at IS NULL')
      .get(m.id, req.user.id).count;

    if (unreadCount > 0) totalUnread++;

    const userObj = sanitizeUser(otherRow);
    if (!lastMsg) {
      newMatches.push({
        matchId: m.id,
        user: userObj,
        createdAt: m.created_at,
      });
    } else {
      conversations.push({
        matchId: m.id,
        user: userObj,
        vanishMode: Boolean(m.vanish_mode),
        unreadCount,
        lastMessage: {
          id: lastMsg.id,
          senderId: lastMsg.sender_id,
          content: lastMsg.content,
          messageType: lastMsg.message_type,
          isVanish: Boolean(lastMsg.is_vanish),
          createdAt: lastMsg.created_at,
        },
      });
    }
  }

  conversations.sort((a, b) => b.lastMessage.createdAt.localeCompare(a.lastMessage.createdAt));

  res.json({ newMatches, conversations, totalUnread });
});

router.post('/with/:targetUserId', authMiddleware, (req, res) => {
  const targetId = req.params.targetUserId;
  if (!targetId || targetId === req.user.id) {
    return res.status(400).json({ error: 'Invalid target user' });
  }
  const blocked = db
    .prepare('SELECT 1 FROM blocks WHERE (blocker_id = ? AND blocked_id = ?) OR (blocker_id = ? AND blocked_id = ?)')
    .get(req.user.id, targetId, targetId, req.user.id);
  if (blocked) {
    return res.status(403).json({ error: 'Cannot message this user' });
  }
  const otherRow = db.prepare('SELECT * FROM users WHERE id = ?').get(targetId);
  if (!otherRow) {
    return res.status(404).json({ error: 'User not found' });
  }

  const [u1, u2] = [req.user.id, targetId].sort();
  let match = db.prepare('SELECT * FROM matches WHERE user1_id = ? AND user2_id = ?').get(u1, u2);
  if (!match) {
    const matchId = uuidv4();
    db.prepare('INSERT INTO matches (id, user1_id, user2_id) VALUES (?, ?, ?)').run(matchId, u1, u2);
    match = db.prepare('SELECT * FROM matches WHERE id = ?').get(matchId);
  }

  res.json({
    matchId: match.id,
    otherUser: sanitizeUser(otherRow),
  });
});

router.get('/:matchId/messages', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  db.prepare("UPDATE messages SET read_at = datetime('now') WHERE match_id = ? AND sender_id != ? AND read_at IS NULL").run(
    ctx.match.id,
    req.user.id
  );

  const rows = db
    .prepare('SELECT * FROM messages WHERE match_id = ? ORDER BY created_at ASC')
    .all(ctx.match.id);

  res.json({
    matchId: ctx.match.id,
    vanishMode: Boolean(ctx.match.vanish_mode),
    otherUser: sanitizeUser(ctx.otherUser),
    messages: rows.map((r) => ({
      id: r.id,
      matchId: r.match_id,
      senderId: r.sender_id,
      content: r.content,
      messageType: r.message_type,
      metadata: safeJsonParse(r.metadata, {}),
      isVanish: Boolean(r.is_vanish),
      readAt: r.read_at,
      createdAt: r.created_at,
    })),
  });
});

router.post('/:matchId/messages', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const content = String(req.body?.content || '').trim();
  const messageType = String(req.body?.messageType || 'text');
  const metadata = req.body?.metadata || {};

  if (!content) {
    return res.status(400).json({ error: 'Message content cannot be empty' });
  }

  const id = uuidv4();
  const isVanish = ctx.match.vanish_mode ? 1 : 0;
  db.prepare(
    `INSERT INTO messages (id, match_id, sender_id, content, message_type, metadata, is_vanish) VALUES (?, ?, ?, ?, ?, ?, ?)`
  ).run(id, ctx.match.id, req.user.id, content, messageType, JSON.stringify(metadata), isVanish);

  const row = db.prepare('SELECT * FROM messages WHERE id = ?').get(id);
  const message = {
    id: row.id,
    matchId: row.match_id,
    senderId: row.sender_id,
    content: row.content,
    messageType: row.message_type,
    metadata: safeJsonParse(row.metadata, {}),
    isVanish: Boolean(row.is_vanish),
    readAt: row.read_at,
    createdAt: row.created_at,
  };

  sendToUser(ctx.otherUser.id, {
    type: 'message:new',
    matchId: ctx.match.id,
    message,
  });

  if (ctx.otherUser.notify_messages) {
    const notifId = uuidv4();
    db.prepare(
      `INSERT INTO notifications (id, user_id, type, title, body, data) VALUES (?, ?, 'message', ?, ?, ?)`
    ).run(notifId, ctx.otherUser.id, `New message from ${req.user.first_name}`, isVanish ? 'Sent a vanish message' : content.slice(0, 80), JSON.stringify({ matchId: ctx.match.id }));
    sendToUser(ctx.otherUser.id, {
      type: 'notification:new',
      notification: { id: notifId, type: 'message', title: `New message from ${req.user.first_name}`, body: isVanish ? 'Sent a vanish message' : content.slice(0, 80) },
    });
  }

  res.status(201).json({ message });
});

router.post('/:matchId/voice', authMiddleware, uploadVoice.single('audio'), (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });
  if (!req.file) return res.status(400).json({ error: 'Audio recording file is required' });

  const durationSeconds = Math.max(1, Number(req.body?.durationSeconds || 1));
  const audioUrl = `/uploads/${req.file.filename}`;
  const id = uuidv4();
  const isVanish = ctx.match.vanish_mode ? 1 : 0;
  const metadata = { audioUrl, durationSeconds };

  db.prepare(
    `INSERT INTO messages (id, match_id, sender_id, content, message_type, metadata, is_vanish) VALUES (?, ?, ?, ?, 'voice', ?, ?)`
  ).run(id, ctx.match.id, req.user.id, `Voice note (${durationSeconds}s)`, JSON.stringify(metadata), isVanish);

  const row = db.prepare('SELECT * FROM messages WHERE id = ?').get(id);
  const message = {
    id: row.id,
    matchId: row.match_id,
    senderId: row.sender_id,
    content: row.content,
    messageType: row.message_type,
    metadata,
    isVanish: Boolean(row.is_vanish),
    readAt: row.read_at,
    createdAt: row.created_at,
  };

  sendToUser(ctx.otherUser.id, {
    type: 'message:new',
    matchId: ctx.match.id,
    message,
  });

  res.status(201).json({ message });
});

router.post('/:matchId/vanish', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const enabled = Boolean(req.body?.enabled);
  db.prepare('UPDATE matches SET vanish_mode = ? WHERE id = ?').run(enabled ? 1 : 0, ctx.match.id);

  if (!enabled) {
    // Clear viewed vanish messages when turning off Vanish Mode
    db.prepare('DELETE FROM messages WHERE match_id = ? AND is_vanish = 1').run(ctx.match.id);
    sendToUser(ctx.otherUser.id, { type: 'message:vanish_cleared', matchId: ctx.match.id });
  }

  sendToUser(ctx.otherUser.id, {
    type: 'vanish:toggled',
    matchId: ctx.match.id,
    enabled,
  });

  res.json({ vanishMode: enabled });
});

router.post('/:matchId/ai/wingman', authMiddleware, async (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const recentRows = db
    .prepare('SELECT sender_id as senderId, content FROM messages WHERE match_id = ? ORDER BY created_at DESC LIMIT 8')
    .all(ctx.match.id)
    .reverse();

  try {
    const result = await generateWingmanSuggestions({
      currentUser: sanitizeUser(req.user),
      matchUser: sanitizeUser(ctx.otherUser),
      recentMessages: recentRows,
    });
    if (!result.configured) {
      return res.status(503).json({ error: result.error, reason: 'ai_not_configured' });
    }
    res.json({ suggestions: result.suggestions });
  } catch (err) {
    res.status(502).json({ error: err.message });
  }
});

router.post('/:matchId/ai/date-planner', authMiddleware, async (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const { vibe, budget, neighborhood, preferredDateTime, dietaryPreferences } = req.body || {};
  try {
    const result = await generateDatePlan({
      currentUser: sanitizeUser(req.user),
      matchUser: sanitizeUser(ctx.otherUser),
      vibe: String(vibe || 'Casual & creative'),
      budget: String(budget || ''),
      neighborhood: String(neighborhood || ''),
      preferredDateTime: String(preferredDateTime || ''),
      dietaryPreferences: String(dietaryPreferences || ''),
    });
    if (!result.configured) {
      return res.status(503).json({ error: result.error, reason: 'ai_not_configured' });
    }
    res.json({ plan: result.plan });
  } catch (err) {
    res.status(502).json({ error: err.message });
  }
});

// Interactive compatibility games
router.get('/:matchId/games', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const sessions = db
    .prepare('SELECT * FROM game_sessions WHERE match_id = ? ORDER BY created_at DESC')
    .all(ctx.match.id)
    .map((s) => ({ ...s, state: safeJsonParse(s.state, {}) }));

  res.json({ games: sessions });
});

router.post('/:matchId/games', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const gameType = req.body?.gameType;
  if (!['this_or_that', 'two_truths', 'compatibility_trivia', 'would_you_rather'].includes(gameType)) {
    return res.status(400).json({ error: 'Unsupported gameType' });
  }

  const initialState =
    gameType === 'this_or_that' || gameType === 'would_you_rather'
      ? {
          prompt: req.body?.prompt || 'Sunrise coffee OR Late-night bites',
          optionA: req.body?.optionA || 'Sunrise coffee',
          optionB: req.body?.optionB || 'Late-night bites',
          picks: req.body?.pick ? { [req.user.id]: req.body.pick } : {},
        }
      : gameType === 'compatibility_trivia'
      ? {
          question: req.body?.question || 'Ideal Sunday morning?',
          options: req.body?.options || ['Farmers market', 'Sleep in', 'Long run', 'Art museum'],
          picks: req.body?.pick ? { [req.user.id]: req.body.pick } : {},
        }
      : {
          statements: req.body?.statements || [],
          lieIndex: req.body?.lieIndex ?? 0,
          guesses: {},
        };

  const gameId = uuidv4();
  db.prepare(
    `INSERT INTO game_sessions (id, match_id, game_type, state, created_by, status) VALUES (?, ?, ?, ?, ?, 'active')`
  ).run(gameId, ctx.match.id, gameType, JSON.stringify(initialState), req.user.id);

  // Also post an interactive game invite message in chat
  const msgId = uuidv4();
  const label =
    gameType === 'this_or_that'
      ? `Invited you to play This or That: ${initialState.prompt}`
      : 'Invited you to play Two Truths & a Lie';
  db.prepare(
    `INSERT INTO messages (id, match_id, sender_id, content, message_type, metadata) VALUES (?, ?, ?, ?, 'game_invite', ?)`
  ).run(msgId, ctx.match.id, req.user.id, label, JSON.stringify({ gameId, gameType }));

  const game = { id: gameId, matchId: ctx.match.id, gameType, state: initialState, createdBy: req.user.id, status: 'active' };
  sendToUser(ctx.otherUser.id, { type: 'game:update', matchId: ctx.match.id, game });

  res.status(201).json({ game });
});

router.post('/:matchId/games/:gameId/move', authMiddleware, (req, res) => {
  const ctx = getAuthorizedMatch(req.params.matchId, req.user.id);
  if (!ctx) return res.status(404).json({ error: 'Conversation not found' });

  const session = db.prepare('SELECT * FROM game_sessions WHERE id = ? AND match_id = ?').get(req.params.gameId, ctx.match.id);
  if (!session) return res.status(404).json({ error: 'Game not found' });

  const state = safeJsonParse(session.state, {});
  if (session.game_type === 'this_or_that') {
    state.picks = state.picks || {};
    state.picks[req.user.id] = req.body?.pick;
  } else if (session.game_type === 'two_truths') {
    state.guesses = state.guesses || {};
    state.guesses[req.user.id] = req.body?.guessIndex;
  }

  const status =
    session.game_type === 'this_or_that' && Object.keys(state.picks).length >= 2
      ? 'completed'
      : session.game_type === 'two_truths' && Object.keys(state.guesses).length >= 1
      ? 'completed'
      : 'active';

  db.prepare('UPDATE game_sessions SET state = ?, status = ? WHERE id = ?').run(JSON.stringify(state), status, session.id);

  const updated = { id: session.id, matchId: ctx.match.id, gameType: session.game_type, state, createdBy: session.created_by, status };
  sendToUser(ctx.otherUser.id, { type: 'game:update', matchId: ctx.match.id, game: updated });

  res.json({ game: updated });
});

export default router;
