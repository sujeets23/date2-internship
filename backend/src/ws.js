import { WebSocketServer } from 'ws';
import { verifyToken } from './middleware/auth.js';

const userSockets = new Map(); // userId -> Set<WebSocket>
const activeCallRequests = new Map(); // callId -> { callerId, calleeId, matchId, status }

export function setupWebSocket(server) {
  const wss = new WebSocketServer({ server, path: '/ws' });

  wss.on('connection', (ws, req) => {
    const url = new URL(req.url, 'http://localhost');
    const token = url.searchParams.get('token');
    if (!token) {
      ws.close(4001, 'Missing token');
      return;
    }

    let userId;
    try {
      const payload = verifyToken(token);
      userId = payload.sub;
    } catch {
      ws.close(4001, 'Invalid token');
      return;
    }

    if (!userSockets.has(userId)) {
      userSockets.set(userId, new Set());
    }
    userSockets.get(userId).add(ws);

    ws.on('message', (raw) => {
      try {
        const msg = JSON.parse(raw.toString());
        handleClientEvent(userId, msg);
      } catch {
        // Ignore malformed JSON
      }
    });

    ws.on('close', () => {
      const set = userSockets.get(userId);
      if (set) {
        set.delete(ws);
        if (set.size === 0) userSockets.delete(userId);
      }
    });
  });

  return wss;
}

function handleClientEvent(senderId, msg) {
  const { type, targetUserId, callId, matchId, payload } = msg;

  switch (type) {
    case 'typing':
      if (targetUserId) {
        sendToUser(targetUserId, { type: 'typing', matchId, userId: senderId, isTyping: Boolean(payload?.isTyping) });
      }
      break;

    // Mutual-consent video calling signaling
    case 'call:request':
      if (targetUserId && callId) {
        activeCallRequests.set(callId, {
          callerId: senderId,
          calleeId: targetUserId,
          matchId,
          status: 'ringing',
        });
        sendToUser(targetUserId, {
          type: 'call:incoming',
          callId,
          matchId,
          callerId: senderId,
          callerName: payload?.callerName || 'Your match',
          callerPhoto: payload?.callerPhoto || '',
        });
      }
      break;

    case 'call:accept': {
      const session = activeCallRequests.get(callId);
      if (session && session.calleeId === senderId) {
        session.status = 'active';
        sendToUser(session.callerId, { type: 'call:accepted', callId, matchId });
        sendToUser(session.calleeId, { type: 'call:accepted', callId, matchId });
      }
      break;
    }

    case 'call:decline': {
      const session = activeCallRequests.get(callId);
      if (session && (session.calleeId === senderId || session.callerId === senderId)) {
        activeCallRequests.delete(callId);
        const otherId = session.callerId === senderId ? session.calleeId : session.callerId;
        sendToUser(otherId, { type: 'call:declined', callId, matchId });
      }
      break;
    }

    case 'call:end': {
      const session = activeCallRequests.get(callId);
      if (session && (session.calleeId === senderId || session.callerId === senderId)) {
        activeCallRequests.delete(callId);
        const otherId = session.callerId === senderId ? session.calleeId : session.callerId;
        sendToUser(otherId, { type: 'call:ended', callId, matchId });
      }
      break;
    }

    case 'call:signal': {
      const session = activeCallRequests.get(callId);
      if (session && session.status === 'active' && targetUserId) {
        sendToUser(targetUserId, { type: 'call:signal', callId, senderId, payload });
      }
      break;
    }
  }
}

export function sendToUser(userId, event) {
  const sockets = userSockets.get(userId);
  if (!sockets) return;
  const serialized = JSON.stringify(event);
  for (const ws of sockets) {
    if (ws.readyState === 1) {
      ws.send(serialized);
    }
  }
}
