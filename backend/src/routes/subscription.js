import express from 'express';
import crypto from 'node:crypto';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, sanitizeUser } from '../middleware/auth.js';

const router = express.Router();

export const SUBSCRIPTION_PLANS = [
  {
    id: 'plan_50',
    name: 'Starter',
    priceInr: 50,
    durationDays: 30,
    billingLabel: '₹50 / month',
    badge: 'STARTER',
    description: 'Essential access to Date² — no free tier.',
  },
  {
    id: 'plan_100',
    name: 'Plus',
    priceInr: 100,
    durationDays: 30,
    billingLabel: '₹100 / month',
    badge: 'POPULAR',
    description: 'Priority in Explore, Likes You & AI Wingman.',
  },
];

function isGatewayConfigured() {
  return Boolean(process.env.RAZORPAY_KEY_ID && process.env.RAZORPAY_KEY_SECRET);
}

router.get('/plans', authMiddleware, (_req, res) => {
  res.json({
    freePlanAvailable: false,
    startingPriceInr: 50,
    currency: 'INR',
    gatewayConfigured: isGatewayConfigured(),
    plans: SUBSCRIPTION_PLANS,
  });
});

router.get('/status', authMiddleware, (req, res) => {
  res.json({
    subscriptionStatus: req.user.subscription_status || 'none',
    subscriptionPlan: req.user.subscription_plan || '',
    subscriptionExpiresAt: req.user.subscription_expires_at || null,
    hasActiveSubscription: req.user.subscription_status === 'active',
    gatewayConfigured: isGatewayConfigured(),
  });
});

router.post('/checkout', authMiddleware, async (req, res) => {
  const planId = String(req.body?.planId || '');
  const plan = SUBSCRIPTION_PLANS.find((p) => p.id === planId);
  if (!plan) {
    return res.status(400).json({ error: 'Select a valid paid plan (₹50 or ₹100/mo)' });
  }

  if (!isGatewayConfigured()) {
    return res.status(503).json({
      error:
        'Payment gateway is not configured on this server. Set RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET in backend/.env to process ₹' +
        plan.priceInr +
        ' INR payments.',
      reason: 'payment_gateway_not_configured',
    });
  }

  try {
    const keyId = process.env.RAZORPAY_KEY_ID;
    const keySecret = process.env.RAZORPAY_KEY_SECRET;
    const auth = Buffer.from(`${keyId}:${keySecret}`).toString('base64');

    const orderRes = await fetch('https://api.razorpay.com/v1/orders', {
      method: 'POST',
      headers: {
        Authorization: `Basic ${auth}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        amount: plan.priceInr * 100,
        currency: 'INR',
        receipt: `date2_${req.user.id.slice(0, 8)}_${Date.now()}`,
        notes: { userId: req.user.id, planId: plan.id },
      }),
    });

    if (!orderRes.ok) {
      const errText = await orderRes.text();
      return res.status(502).json({ error: `Razorpay order creation failed: ${errText}` });
    }

    const order = await orderRes.json();
    db.prepare(
      `INSERT INTO subscriptions (id, user_id, plan_id, amount_inr, gateway, order_id, status) VALUES (?, ?, ?, ?, 'razorpay', ?, 'created')`
    ).run(uuidv4(), req.user.id, plan.id, plan.priceInr, order.id);

    res.json({
      orderId: order.id,
      amountPaise: order.amount,
      currency: 'INR',
      keyId,
      plan,
    });
  } catch (err) {
    res.status(502).json({ error: err.message });
  }
});

router.post('/verify-payment', authMiddleware, (req, res) => {
  if (!isGatewayConfigured()) {
    return res.status(503).json({
      error: 'RAZORPAY_KEY_ID and RAZORPAY_KEY_SECRET are required to verify payments.',
      reason: 'payment_gateway_not_configured',
    });
  }

  const { orderId, paymentId, signature, planId } = req.body || {};
  const plan = SUBSCRIPTION_PLANS.find((p) => p.id === planId);
  if (!orderId || !paymentId || !signature || !plan) {
    return res.status(400).json({ error: 'orderId, paymentId, signature, and planId are required' });
  }

  const expected = crypto
    .createHmac('sha256', process.env.RAZORPAY_KEY_SECRET)
    .update(`${orderId}|${paymentId}`)
    .digest('hex');

  if (expected !== signature) {
    return res.status(400).json({ error: 'Invalid payment signature' });
  }

  const expiresAt = new Date(Date.now() + plan.durationDays * 24 * 60 * 60 * 1000).toISOString();

  db.prepare(
    `UPDATE subscriptions SET payment_id = ?, status = 'active', expires_at = ? WHERE order_id = ? AND user_id = ?`
  ).run(paymentId, expiresAt, orderId, req.user.id);

  db.prepare(
    `UPDATE users SET subscription_status = 'active', subscription_plan = ?, subscription_expires_at = ?, updated_at = datetime('now') WHERE id = ?`
  ).run(plan.id, expiresAt, req.user.id);

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({
    activated: true,
    user: sanitizeUser(updated, { includePrivate: true }),
  });
});

export default router;
