import { DatabaseSync } from 'node:sqlite';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import bcrypt from 'bcryptjs';
import { v4 as uuidv4 } from 'uuid';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const dbPath = path.join(__dirname, '..', 'date2.sqlite');

export const db = new DatabaseSync(dbPath);

db.exec('PRAGMA journal_mode = WAL;');
db.exec('PRAGMA foreign_keys = ON;');

export function initDb() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS users (
      id TEXT PRIMARY KEY,
      email TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      first_name TEXT NOT NULL,
      date_of_birth TEXT,
      age INTEGER,
      city TEXT DEFAULT 'Brooklyn, NY',
      pronouns TEXT DEFAULT '',
      prompt_question TEXT DEFAULT 'A perfect Sunday',
      prompt_answer TEXT DEFAULT '',
      interests TEXT DEFAULT '[]',
      photos TEXT DEFAULT '[]',
      onboarding_complete INTEGER DEFAULT 0,
      email_verified INTEGER DEFAULT 0,
      kyc_status TEXT DEFAULT 'unverified',
      profile_visible INTEGER DEFAULT 1,
      notify_matches INTEGER DEFAULT 1,
      notify_messages INTEGER DEFAULT 1,
      filter_min_age INTEGER DEFAULT 21,
      filter_max_age INTEGER DEFAULT 38,
      filter_max_distance INTEGER DEFAULT 25,
      filter_interests TEXT DEFAULT '[]',
      distance_miles INTEGER DEFAULT 2,
      subscription_status TEXT DEFAULT 'none',
      subscription_plan TEXT DEFAULT '',
      subscription_expires_at TEXT,
      created_at TEXT DEFAULT (datetime('now')),
      updated_at TEXT DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS subscriptions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      plan_id TEXT NOT NULL,
      amount_inr INTEGER NOT NULL,
      gateway TEXT NOT NULL,
      order_id TEXT,
      payment_id TEXT,
      status TEXT NOT NULL,
      expires_at TEXT,
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS email_otps (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      email TEXT NOT NULL,
      code_hash TEXT NOT NULL,
      purpose TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      used INTEGER DEFAULT 0,
      attempts INTEGER DEFAULT 0,
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS kyc_submissions (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      issuing_country TEXT DEFAULT 'United States',
      id_type TEXT NOT NULL,
      id_number_masked TEXT DEFAULT '',
      id_document_path TEXT NOT NULL,
      id_back_path TEXT DEFAULT '',
      selfie_path TEXT NOT NULL,
      provider TEXT NOT NULL,
      status TEXT NOT NULL,
      notes TEXT DEFAULT '',
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS swipes (
      id TEXT PRIMARY KEY,
      swiper_id TEXT NOT NULL,
      target_id TEXT NOT NULL,
      action TEXT NOT NULL CHECK(action IN ('like', 'pass')),
      created_at TEXT DEFAULT (datetime('now')),
      UNIQUE(swiper_id, target_id),
      FOREIGN KEY (swiper_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (target_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS matches (
      id TEXT PRIMARY KEY,
      user1_id TEXT NOT NULL,
      user2_id TEXT NOT NULL,
      vanish_mode INTEGER DEFAULT 0,
      created_at TEXT DEFAULT (datetime('now')),
      UNIQUE(user1_id, user2_id),
      FOREIGN KEY (user1_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (user2_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS messages (
      id TEXT PRIMARY KEY,
      match_id TEXT NOT NULL,
      sender_id TEXT NOT NULL,
      content TEXT NOT NULL,
      message_type TEXT DEFAULT 'text',
      metadata TEXT DEFAULT '{}',
      is_vanish INTEGER DEFAULT 0,
      read_at TEXT,
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE,
      FOREIGN KEY (sender_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS game_sessions (
      id TEXT PRIMARY KEY,
      match_id TEXT NOT NULL,
      game_type TEXT NOT NULL,
      state TEXT NOT NULL,
      created_by TEXT NOT NULL,
      status TEXT DEFAULT 'active',
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (match_id) REFERENCES matches(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS blocks (
      id TEXT PRIMARY KEY,
      blocker_id TEXT NOT NULL,
      blocked_id TEXT NOT NULL,
      created_at TEXT DEFAULT (datetime('now')),
      UNIQUE(blocker_id, blocked_id),
      FOREIGN KEY (blocker_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (blocked_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS reports (
      id TEXT PRIMARY KEY,
      reporter_id TEXT NOT NULL,
      reported_id TEXT NOT NULL,
      reason TEXT NOT NULL,
      details TEXT DEFAULT '',
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (reporter_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY (reported_id) REFERENCES users(id) ON DELETE CASCADE
    );

    CREATE TABLE IF NOT EXISTS notifications (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      type TEXT NOT NULL,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      data TEXT DEFAULT '{}',
      is_read INTEGER DEFAULT 0,
      created_at TEXT DEFAULT (datetime('now')),
      FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
    );
  `);

  // Safe migrations for existing SQLite databases
  const cols = db.prepare('PRAGMA table_info(users)').all().map((c) => c.name);
  if (!cols.includes('subscription_status')) {
    db.exec("ALTER TABLE users ADD COLUMN subscription_status TEXT DEFAULT 'none';");
    db.exec("ALTER TABLE users ADD COLUMN subscription_plan TEXT DEFAULT '';");
    db.exec('ALTER TABLE users ADD COLUMN subscription_expires_at TEXT;');
    db.prepare(
      "UPDATE users SET subscription_status = 'active', subscription_plan = 'plan_50', subscription_expires_at = datetime('now', '+30 days') WHERE id = 'user-alex'"
    ).run();
  }
  const kycCols = db.prepare('PRAGMA table_info(kyc_submissions)').all().map((c) => c.name);
  if (!kycCols.includes('issuing_country')) {
    db.exec("ALTER TABLE kyc_submissions ADD COLUMN issuing_country TEXT DEFAULT 'United States';");
    db.exec("ALTER TABLE kyc_submissions ADD COLUMN id_number_masked TEXT DEFAULT '';");
    db.exec("ALTER TABLE kyc_submissions ADD COLUMN id_back_path TEXT DEFAULT '';");
  }
  if (!cols.includes('username')) {
    db.exec("ALTER TABLE users ADD COLUMN username TEXT DEFAULT '';");
    db.exec("ALTER TABLE users ADD COLUMN bio TEXT DEFAULT '';");
    db.exec("ALTER TABLE users ADD COLUMN gender_identity TEXT DEFAULT '';");
    db.exec("ALTER TABLE users ADD COLUMN sex TEXT DEFAULT '';");
    db.exec("ALTER TABLE users ADD COLUMN discovery_preferences TEXT DEFAULT '[]';");
    db.exec("ALTER TABLE users ADD COLUMN orientation TEXT DEFAULT '';");
    db.exec("ALTER TABLE users ADD COLUMN show_orientation INTEGER DEFAULT 1;");
    db.exec("ALTER TABLE users ADD COLUMN looking_for TEXT DEFAULT '[]';");
    db.exec("ALTER TABLE users ADD COLUMN onboarding_step INTEGER DEFAULT 1;");
    db.prepare("UPDATE users SET username = 'alex' WHERE id = 'user-alex'").run();
  }
  db.prepare("UPDATE users SET subscription_plan = 'plan_50' WHERE subscription_plan = 'monthly_99'").run();

  seedIfEmpty();
}

function seedIfEmpty() {
  const count = db.prepare('SELECT COUNT(*) as count FROM users').get().count;
  if (count > 0) return;

  const passwordHash = bcrypt.hashSync('DateSquare2026!', 10);

  const seedUsers = [
    {
      id: 'user-alex',
      email: 'alex@example.com',
      first_name: 'Alex',
      date_of_birth: '1998-11-01',
      age: 28,
      city: 'Brooklyn, NY',
      pronouns: 'They/Them',
      prompt_question: 'A perfect Sunday',
      prompt_answer: 'Coffee, a long walk, and nowhere to be.',
      interests: ['Film photos', 'Good coffee', 'Live music'],
      photos: [
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'unverified',
      distance_miles: 1,
      filter_min_age: 25,
      filter_max_age: 35,
      filter_max_distance: 15,
    },
    {
      id: 'user-maya',
      email: 'maya@example.com',
      first_name: 'Maya',
      date_of_birth: '1999-04-14',
      age: 27,
      city: 'Brooklyn, NY',
      pronouns: 'She/Her',
      prompt_question: 'A perfect Sunday',
      prompt_answer: 'A long walk with my film camera, then a matinee at the little cinema.',
      interests: ['Film photos', 'Good coffee', 'Indie films'],
      photos: [
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 2,
    },
    {
      id: 'user-jordan',
      email: 'jordan@example.com',
      first_name: 'Jordan',
      date_of_birth: '1998-07-22',
      age: 28,
      city: 'Brooklyn, NY',
      pronouns: 'He/Him',
      prompt_question: 'My go-to late night move',
      prompt_answer: 'Vinyl records, ramen on Bedford Ave, and an impromptu rooftop hang.',
      interests: ['Live music', 'Good coffee', 'Cooking'],
      photos: [
        'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 4,
    },
    {
      id: 'user-samira',
      email: 'samira@example.com',
      first_name: 'Samira',
      date_of_birth: '2000-02-19',
      age: 26,
      city: 'Manhattan, NY',
      pronouns: 'She/Her',
      prompt_question: 'A perfect Sunday',
      prompt_answer: 'Smorgasburg market tasting, iced matcha, and sketching in the park.',
      interests: ['Food markets', 'Good coffee', 'Museums'],
      photos: [
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 5,
    },
    {
      id: 'user-nico',
      email: 'nico@example.com',
      first_name: 'Nico',
      date_of_birth: '1997-09-03',
      age: 29,
      city: 'Queens, NY',
      pronouns: 'He/They',
      prompt_question: 'Where you’ll find me on weekends',
      prompt_answer: 'Upstate trail hikes at 7am followed by a giant sourdough bagel.',
      interests: ['Hiking', 'Long walks', 'Weekend trips'],
      photos: [
        'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1488161628813-04466f872be2?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 8,
    },
    {
      id: 'user-elena',
      email: 'elena@example.com',
      first_name: 'Elena',
      date_of_birth: '1999-12-10',
      age: 26,
      city: 'Brooklyn, NY',
      pronouns: 'She/Her',
      prompt_question: 'A perfect Sunday',
      prompt_answer: 'Pottery studio in Greenpoint, then golden hour on the pier.',
      interests: ['Museums', 'Books', 'Indie films'],
      photos: [
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 3,
    },
    {
      id: 'user-marcus',
      email: 'marcus@example.com',
      first_name: 'Marcus',
      date_of_birth: '1996-05-27',
      age: 30,
      city: 'Brooklyn, NY',
      pronouns: 'He/Him',
      prompt_question: 'I’m weirdly good at',
      prompt_answer: 'Making fresh pasta from scratch without a recipe.',
      interests: ['Cooking', 'Live music', 'Food markets'],
      photos: [
        'https://images.unsplash.com/photo-1504257432389-52343af06ae3?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 6,
    },
    {
      id: 'user-chloe',
      email: 'chloe@example.com',
      first_name: 'Chloe',
      date_of_birth: '2001-03-15',
      age: 25,
      city: 'Manhattan, NY',
      pronouns: 'She/They',
      prompt_question: 'A perfect Sunday',
      prompt_answer: 'Browsing indie bookstores and finding a quiet corner espresso bar.',
      interests: ['Books', 'Good coffee', 'Film photos'],
      photos: [
        'https://images.unsplash.com/photo-1517365830460-955ce3ccd263?auto=format&fit=crop&w=800&q=80'
      ],
      onboarding_complete: 1,
      email_verified: 1,
      kyc_status: 'verified',
      distance_miles: 7,
    }
  ];

  const insertUser = db.prepare(`
    INSERT INTO users (
      id, email, password_hash, first_name, date_of_birth, age, city, pronouns,
      prompt_question, prompt_answer, interests, photos, onboarding_complete,
      email_verified, kyc_status, distance_miles, filter_min_age, filter_max_age, filter_max_distance,
      subscription_status, subscription_plan, subscription_expires_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'active', 'plan_50', datetime('now', '+30 days'))
  `);

  for (const u of seedUsers) {
    insertUser.run(
      u.id,
      u.email,
      passwordHash,
      u.first_name,
      u.date_of_birth,
      u.age,
      u.city,
      u.pronouns,
      u.prompt_question,
      u.prompt_answer,
      JSON.stringify(u.interests),
      JSON.stringify(u.photos),
      u.onboarding_complete,
      u.email_verified,
      u.kyc_status,
      u.distance_miles,
      u.filter_min_age ?? 21,
      u.filter_max_age ?? 38,
      u.filter_max_distance ?? 25
    );
  }

  // Seed matches for Alex with Maya, Jordan, Samira, Nico
  const seedMatches = [
    { id: 'match-alex-maya', u1: 'user-alex', u2: 'user-maya' },
    { id: 'match-alex-jordan', u1: 'user-alex', u2: 'user-jordan' },
    { id: 'match-alex-samira', u1: 'user-alex', u2: 'user-samira' },
    { id: 'match-alex-nico', u1: 'user-alex', u2: 'user-nico' }
  ];

  const insertMatch = db.prepare(`INSERT INTO matches (id, user1_id, user2_id) VALUES (?, ?, ?)`);
  const insertSwipe = db.prepare(`INSERT INTO swipes (id, swiper_id, target_id, action) VALUES (?, ?, ?, 'like')`);

  for (const m of seedMatches) {
    insertMatch.run(m.id, m.u1, m.u2);
    insertSwipe.run(uuidv4(), m.u1, m.u2);
    insertSwipe.run(uuidv4(), m.u2, m.u1);
  }

  // Incoming likes for Alex (Elena and Marcus liked Alex!)
  insertSwipe.run(uuidv4(), 'user-elena', 'user-alex');
  insertSwipe.run(uuidv4(), 'user-marcus', 'user-alex');

  // Seed messages matching the PDF Chat & Chat Thread screens
  const insertMsg = db.prepare(`
    INSERT INTO messages (id, match_id, sender_id, content, message_type, read_at, created_at)
    VALUES (?, ?, ?, ?, 'text', ?, ?)
  `);

  insertMsg.run(uuidv4(), 'match-alex-maya', 'user-maya', 'Okay, important question: what’s your ideal slow Sunday?', '2026-12-04 09:23:00', '2026-12-04 09:23:00');
  insertMsg.run(uuidv4(), 'match-alex-maya', 'user-alex', 'Coffee, a long walk, and a movie without checking my phone once.', '2026-12-04 09:26:00', '2026-12-04 09:26:00');
  insertMsg.run(uuidv4(), 'match-alex-maya', 'user-maya', 'That little cinema on the corner?', null, '2026-12-04 09:38:00');
  insertMsg.run(uuidv4(), 'match-alex-maya', 'user-maya', 'Exactly. Want to go Saturday?', null, '2026-12-04 09:40:00');

  insertMsg.run(uuidv4(), 'match-alex-jordan', 'user-jordan', 'I’m making you a playlist.', '2026-12-04 08:40:00', '2026-12-04 08:40:00');
  insertMsg.run(uuidv4(), 'match-alex-samira', 'user-samira', 'Sunday at the market sounds perfect.', null, '2026-12-04 06:30:00');
  insertMsg.run(uuidv4(), 'match-alex-nico', 'user-alex', 'There’s a trail I think you’d love.', '2026-12-03 14:00:00', '2026-12-03 14:00:00');

  // Seed notifications for Alex
  const insertNotif = db.prepare(`
    INSERT INTO notifications (id, user_id, type, title, body, data, is_read)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `);
  insertNotif.run(uuidv4(), 'user-alex', 'match', 'New match with Maya', 'You both love film photography.', JSON.stringify({ matchId: 'match-alex-maya' }), 0);
  insertNotif.run(uuidv4(), 'user-alex', 'like', 'Someone new likes you', 'Elena liked your profile.', JSON.stringify({ userId: 'user-elena' }), 0);
}
