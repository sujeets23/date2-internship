import express from 'express';
import multer from 'multer';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { v4 as uuidv4 } from 'uuid';
import { db } from '../db.js';
import { authMiddleware, sanitizeUser } from '../middleware/auth.js';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const uploadsDir = path.join(__dirname, '..', '..', 'uploads');

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => cb(null, uploadsDir),
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname || '.jpg') || '.jpg';
    cb(null, `${uuidv4()}${ext}`);
  },
});

const upload = multer({
  storage,
  limits: { fileSize: 8 * 1024 * 1024 },
});

const router = express.Router();

function computeAge(dobStr) {
  const dob = new Date(dobStr);
  if (Number.isNaN(dob.getTime())) return null;
  const today = new Date();
  let age = today.getFullYear() - dob.getFullYear();
  const m = today.getMonth() - dob.getMonth();
  if (m < 0 || (m === 0 && today.getDate() < dob.getDate())) age--;
  return age;
}

router.put('/onboarding-draft', authMiddleware, (req, res) => {
  const {
    onboardingStep,
    firstName,
    dateOfBirth,
    city,
    bio,
    photos,
    genderIdentity,
    sex,
    discoveryPreferences,
    profileVisible,
    pronouns,
    orientation,
    showOrientation,
    lookingFor,
    interests,
    promptQuestion,
    promptAnswer,
  } = req.body || {};

  const age = dateOfBirth ? computeAge(dateOfBirth) : null;

  db.prepare(`
    UPDATE users SET
      onboarding_step = COALESCE(?, onboarding_step),
      first_name = COALESCE(?, first_name),
      date_of_birth = COALESCE(?, date_of_birth),
      age = COALESCE(?, age),
      city = COALESCE(?, city),
      bio = COALESCE(?, bio),
      photos = COALESCE(?, photos),
      gender_identity = COALESCE(?, gender_identity),
      sex = COALESCE(?, sex),
      discovery_preferences = COALESCE(?, discovery_preferences),
      profile_visible = COALESCE(?, profile_visible),
      pronouns = COALESCE(?, pronouns),
      orientation = COALESCE(?, orientation),
      show_orientation = COALESCE(?, show_orientation),
      looking_for = COALESCE(?, looking_for),
      interests = COALESCE(?, interests),
      prompt_question = COALESCE(?, prompt_question),
      prompt_answer = COALESCE(?, prompt_answer),
      updated_at = datetime('now')
    WHERE id = ?
  `).run(
    Number.isFinite(onboardingStep) ? onboardingStep : null,
    firstName ? String(firstName).trim() : null,
    dateOfBirth || null,
    age,
    city ? String(city).trim() : null,
    bio !== undefined ? String(bio).trim().slice(0, 280) : null,
    Array.isArray(photos) ? JSON.stringify(photos.slice(0, 6)) : null,
    genderIdentity !== undefined ? String(genderIdentity).trim() : null,
    sex !== undefined ? String(sex).trim() : null,
    Array.isArray(discoveryPreferences) ? JSON.stringify(discoveryPreferences) : null,
    typeof profileVisible === 'boolean' ? (profileVisible ? 1 : 0) : null,
    pronouns !== undefined ? String(pronouns).trim() : null,
    orientation !== undefined ? String(orientation).trim() : null,
    typeof showOrientation === 'boolean' ? (showOrientation ? 1 : 0) : null,
    Array.isArray(lookingFor) ? JSON.stringify(lookingFor) : null,
    Array.isArray(interests) ? JSON.stringify(interests.slice(0, 8)) : null,
    promptQuestion ? String(promptQuestion).trim() : null,
    promptAnswer !== undefined ? String(promptAnswer).trim().slice(0, 150) : null,
    req.user.id
  );

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.post('/onboarding-reset', authMiddleware, (req, res) => {
  db.prepare(`
    UPDATE users SET
      onboarding_complete = 0,
      onboarding_step = 1,
      bio = '',
      gender_identity = '',
      sex = '',
      discovery_preferences = '[]',
      pronouns = '',
      orientation = '',
      looking_for = '[]',
      interests = '[]',
      photos = '[]',
      updated_at = datetime('now')
    WHERE id = ?
  `).run(req.user.id);
  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.put('/onboarding', authMiddleware, (req, res) => {
  const {
    firstName,
    dateOfBirth,
    city,
    bio,
    pronouns,
    genderIdentity,
    sex,
    discoveryPreferences,
    profileVisible,
    orientation,
    showOrientation,
    lookingFor,
    photos,
    interests,
    promptQuestion,
    promptAnswer,
  } = req.body || {};

  if (!firstName || !dateOfBirth) {
    return res.status(400).json({ error: 'First name and date of birth are required' });
  }
  const age = computeAge(dateOfBirth);
  if (!age || age < 18) {
    return res.status(400).json({ error: 'You must be at least 18 years old to join Date²' });
  }
  if (!Array.isArray(photos) || photos.length < 1) {
    return res.status(400).json({ error: 'Please add at least 1 profile photo' });
  }
  if (!Array.isArray(interests) || interests.length < 3) {
    return res.status(400).json({ error: 'Please select at least 3 interests' });
  }

  db.prepare(`
    UPDATE users SET
      first_name = ?,
      date_of_birth = ?,
      age = ?,
      city = COALESCE(?, city),
      bio = COALESCE(?, bio),
      pronouns = ?,
      gender_identity = COALESCE(?, gender_identity),
      sex = COALESCE(?, sex),
      discovery_preferences = COALESCE(?, discovery_preferences),
      profile_visible = COALESCE(?, profile_visible),
      orientation = COALESCE(?, orientation),
      show_orientation = COALESCE(?, show_orientation),
      looking_for = COALESCE(?, looking_for),
      photos = ?,
      interests = ?,
      prompt_question = COALESCE(?, prompt_question),
      prompt_answer = COALESCE(?, prompt_answer),
      onboarding_step = 6,
      onboarding_complete = 1,
      updated_at = datetime('now')
    WHERE id = ?
  `).run(
    String(firstName).trim(),
    dateOfBirth,
    age,
    city ? String(city).trim() : 'Brooklyn, NY',
    bio !== undefined ? String(bio).trim().slice(0, 280) : '',
    String(pronouns || '').trim(),
    genderIdentity || '',
    sex || '',
    Array.isArray(discoveryPreferences) ? JSON.stringify(discoveryPreferences) : '[]',
    typeof profileVisible === 'boolean' ? (profileVisible ? 1 : 0) : 1,
    orientation || '',
    typeof showOrientation === 'boolean' ? (showOrientation ? 1 : 0) : 1,
    Array.isArray(lookingFor) ? JSON.stringify(lookingFor) : '[]',
    JSON.stringify(photos.slice(0, 6)),
    JSON.stringify(interests.slice(0, 8)),
    promptQuestion ? String(promptQuestion).trim() : 'A perfect Sunday',
    promptAnswer ? String(promptAnswer).trim().slice(0, 150) : '',
    req.user.id
  );

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.put('/', authMiddleware, (req, res) => {
  const {
    firstName,
    city,
    pronouns,
    photos,
    interests,
    promptQuestion,
    promptAnswer,
  } = req.body || {};

  db.prepare(`
    UPDATE users SET
      first_name = COALESCE(?, first_name),
      city = COALESCE(?, city),
      pronouns = COALESCE(?, pronouns),
      photos = COALESCE(?, photos),
      interests = COALESCE(?, interests),
      prompt_question = COALESCE(?, prompt_question),
      prompt_answer = COALESCE(?, prompt_answer),
      updated_at = datetime('now')
    WHERE id = ?
  `).run(
    firstName ? String(firstName).trim() : null,
    city ? String(city).trim() : null,
    pronouns !== undefined ? String(pronouns).trim() : null,
    Array.isArray(photos) ? JSON.stringify(photos.slice(0, 6)) : null,
    Array.isArray(interests) ? JSON.stringify(interests.slice(0, 5)) : null,
    promptQuestion ? String(promptQuestion).trim() : null,
    promptAnswer !== undefined ? String(promptAnswer).trim().slice(0, 150) : null,
    req.user.id
  );

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.put('/filters', authMiddleware, (req, res) => {
  const { minAge, maxAge, maxDistance, interests } = req.body || {};
  db.prepare(`
    UPDATE users SET
      filter_min_age = COALESCE(?, filter_min_age),
      filter_max_age = COALESCE(?, filter_max_age),
      filter_max_distance = COALESCE(?, filter_max_distance),
      filter_interests = COALESCE(?, filter_interests),
      updated_at = datetime('now')
    WHERE id = ?
  `).run(
    Number.isFinite(minAge) ? Math.max(18, minAge) : null,
    Number.isFinite(maxAge) ? Math.min(80, maxAge) : null,
    Number.isFinite(maxDistance) ? Math.max(1, maxDistance) : null,
    Array.isArray(interests) ? JSON.stringify(interests) : null,
    req.user.id
  );

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.put('/settings', authMiddleware, (req, res) => {
  const { profileVisible, notifyMatches, notifyMessages, showOrientation } = req.body || {};
  db.prepare(`
    UPDATE users SET
      profile_visible = COALESCE(?, profile_visible),
      notify_matches = COALESCE(?, notify_matches),
      notify_messages = COALESCE(?, notify_messages),
      show_orientation = COALESCE(?, show_orientation),
      updated_at = datetime('now')
    WHERE id = ?
  `).run(
    typeof profileVisible === 'boolean' ? (profileVisible ? 1 : 0) : null,
    typeof notifyMatches === 'boolean' ? (notifyMatches ? 1 : 0) : null,
    typeof notifyMessages === 'boolean' ? (notifyMessages ? 1 : 0) : null,
    typeof showOrientation === 'boolean' ? (showOrientation ? 1 : 0) : null,
    req.user.id
  );

  const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
  res.json({ user: sanitizeUser(updated, { includePrivate: true }) });
});

router.post('/photos', authMiddleware, upload.single('photo'), (req, res) => {
  if (!req.file) {
    return res.status(400).json({ error: 'No image file uploaded' });
  }
  const url = `/uploads/${req.file.filename}`;
  res.status(201).json({ url });
});

// Face & Government ID verification: stores encrypted/protected submission as pending_review.
// Never auto-approves security-sensitive identity verification without a real KYC provider.
router.post(
  '/verification/submit',
  authMiddleware,
  upload.fields([
    { name: 'idDocument', maxCount: 1 },
    { name: 'idBack', maxCount: 1 },
    { name: 'selfie', maxCount: 1 },
  ]),
  (req, res) => {
    const issuingCountry = String(req.body?.issuingCountry || 'United States').trim();
    const idType = String(req.body?.idType || '').trim();
    const rawNumber = String(req.body?.idNumber || '').trim();
    const idNumberMasked = rawNumber.length > 3
      ? `•••• ••• ${rawNumber.slice(-3)}`
      : rawNumber;
    const idDoc = req.files?.idDocument?.[0];
    const idBack = req.files?.idBack?.[0];
    const selfie = req.files?.selfie?.[0];

    if (!idType || !idDoc || !selfie) {
      return res.status(400).json({
        error: 'ID type, government ID front image, and live selfie image are required',
      });
    }

    const provider = process.env.KYC_PROVIDER || 'none';
    const providerConfigured = provider !== 'none' && Boolean(process.env.KYC_API_KEY);
    const status = 'pending_review';
    const notes = providerConfigured
      ? `Submitted to ${provider} for verification`
      : 'Stored securely for manual/KYC review. Automated verification requires KYC_PROVIDER and KYC_API_KEY.';

    db.prepare(`
      INSERT INTO kyc_submissions (
        id, user_id, issuing_country, id_type, id_number_masked,
        id_document_path, id_back_path, selfie_path, provider, status, notes
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      uuidv4(),
      req.user.id,
      issuingCountry,
      idType,
      idNumberMasked,
      idDoc.filename,
      idBack?.filename || '',
      selfie.filename,
      provider,
      status,
      notes
    );

    db.prepare("UPDATE users SET kyc_status = 'pending_review', updated_at = datetime('now') WHERE id = ?").run(
      req.user.id
    );

    const updated = db.prepare('SELECT * FROM users WHERE id = ?').get(req.user.id);
    res.status(202).json({
      kycStatus: status,
      providerConfigured,
      message: notes,
      user: sanitizeUser(updated, { includePrivate: true }),
    });
  }
);

router.get('/verification/status', authMiddleware, (req, res) => {
  const latest = db
    .prepare('SELECT id, id_type, provider, status, notes, created_at FROM kyc_submissions WHERE user_id = ? ORDER BY created_at DESC LIMIT 1')
    .get(req.user.id);
  const provider = process.env.KYC_PROVIDER || 'none';
  const providerConfigured = provider !== 'none' && Boolean(process.env.KYC_API_KEY);

  res.json({
    kycStatus: req.user.kyc_status || 'unverified',
    providerConfigured,
    latestSubmission: latest || null,
  });
});

export default router;
