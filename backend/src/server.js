import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { initDb } from './db.js';
import { setupWebSocket } from './ws.js';
import authRoutes from './routes/auth.js';
import profileRoutes from './routes/profile.js';
import discoveryRoutes from './routes/discovery.js';
import chatRoutes from './routes/chat.js';
import safetyRoutes from './routes/safety.js';
import subscriptionRoutes from './routes/subscription.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
initDb();

const app = express();
app.use(cors({ origin: process.env.CLIENT_ORIGIN || '*' }));
app.use(express.json({ limit: '4mb' }));
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

app.get('/api/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'date2-backend',
    integrations: {
      smtpConfigured: Boolean(process.env.SMTP_HOST && process.env.SMTP_USER && process.env.SMTP_PASS),
      geminiConfigured: Boolean(process.env.GEMINI_API_KEY),
      kycConfigured: Boolean(process.env.KYC_PROVIDER && process.env.KYC_PROVIDER !== 'none' && process.env.KYC_API_KEY),
      razorpayConfigured: Boolean(process.env.RAZORPAY_KEY_ID && process.env.RAZORPAY_KEY_SECRET),
    },
  });
});

app.use('/api/auth', authRoutes);
app.use('/api/profile', profileRoutes);
app.use('/api/discovery', discoveryRoutes);
app.use('/api/chats', chatRoutes);
app.use('/api/safety', safetyRoutes);
app.use('/api/subscription', subscriptionRoutes);

const port = Number(process.env.PORT || 3001);
const server = http.createServer(app);
setupWebSocket(server);

server.listen(port, () => {
  console.log(`Date² backend listening on http://localhost:${port}`);
});
