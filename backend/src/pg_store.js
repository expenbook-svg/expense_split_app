import pg from 'pg';

const { Pool } = pg;

export class PgStore {
  constructor(connectionString) {
    this.pool = new Pool({
      connectionString,
      ssl: { rejectUnauthorized: false },
    });
  }

  async init() {
    await this.pool.query(`
      CREATE TABLE IF NOT EXISTS profiles (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL,
        monthly_cap DOUBLE PRECISION NOT NULL DEFAULT 2400,
        currency_symbol TEXT NOT NULL DEFAULT '$',
        avatar_url TEXT NOT NULL DEFAULT ''
      );

      CREATE TABLE IF NOT EXISTS expenses (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        amount DOUBLE PRECISION NOT NULL,
        category TEXT NOT NULL,
        date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
        note TEXT NOT NULL DEFAULT '',
        split_friend_ids JSONB NOT NULL DEFAULT '[]'::jsonb,
        paid_by_me BOOLEAN NOT NULL DEFAULT TRUE,
        receipt_url TEXT NOT NULL DEFAULT ''
      );

      CREATE TABLE IF NOT EXISTS friends (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        initials TEXT NOT NULL,
        net_balance DOUBLE PRECISION NOT NULL DEFAULT 0,
        avatar_url TEXT NOT NULL DEFAULT ''
      );

      CREATE TABLE IF NOT EXISTS split_groups (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        member_count INTEGER NOT NULL DEFAULT 3,
        settled_count INTEGER NOT NULL DEFAULT 0,
        net_balance DOUBLE PRECISION NOT NULL DEFAULT 0
      );

      CREATE TABLE IF NOT EXISTS app_users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        username TEXT UNIQUE NOT NULL,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );

      CREATE TABLE IF NOT EXISTS goals (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        saved_amount DOUBLE PRECISION NOT NULL DEFAULT 0,
        target_amount DOUBLE PRECISION NOT NULL DEFAULT 1000,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );

      CREATE TABLE IF NOT EXISTS group_messages (
        id TEXT PRIMARY KEY,
        group_id TEXT NOT NULL,
        sender_name TEXT NOT NULL,
        text TEXT NOT NULL,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );

      ALTER TABLE expenses ADD COLUMN IF NOT EXISTS group_id TEXT NOT NULL DEFAULT '';
      ALTER TABLE expenses ADD COLUMN IF NOT EXISTS group_name TEXT NOT NULL DEFAULT '';
      ALTER TABLE split_groups ADD COLUMN IF NOT EXISTS member_ids JSONB NOT NULL DEFAULT '[]'::jsonb;
      ALTER TABLE split_groups ADD COLUMN IF NOT EXISTS admin_name TEXT NOT NULL DEFAULT 'You';
      ALTER TABLE split_groups ADD COLUMN IF NOT EXISTS avatar_url TEXT NOT NULL DEFAULT '';
      ALTER TABLE app_users ADD COLUMN IF NOT EXISTS avatar_url TEXT NOT NULL DEFAULT '';
    `);

    const { rows: profileRows } = await this.pool.query('SELECT id FROM profiles LIMIT 1');
    if (profileRows.length === 0) {
      await this.pool.query(
        `INSERT INTO profiles (id, name, email, monthly_cap, currency_symbol)
         VALUES ('default', 'User', '', 2400, '$')`,
      );
    }
  }

  async getState() {
    const [pRes, eRes, fRes, gRes, goalRes] = await Promise.all([
      this.pool.query('SELECT name, email, monthly_cap, currency_symbol, avatar_url FROM profiles WHERE id = $1', ['default']),
      this.pool.query('SELECT id, title, amount, category, date, note, split_friend_ids, paid_by_me, receipt_url, group_id, group_name FROM expenses ORDER BY date DESC'),
      this.pool.query('SELECT id, name, initials, net_balance, avatar_url FROM friends ORDER BY name ASC'),
      this.pool.query('SELECT id, name, member_count, settled_count, net_balance, member_ids, admin_name, avatar_url FROM split_groups ORDER BY name ASC'),
      this.pool.query('SELECT id, title, saved_amount, target_amount FROM goals ORDER BY created_at DESC'),
    ]);

    const p = pRes.rows[0] || {
      name: 'Maya Chen',
      email: 'maya.chen@veloce.app',
      monthly_cap: 2400,
      currency_symbol: '$',
      avatar_url: '',
    };

    return {
      profile: {
        name: p.name,
        email: p.email,
        monthlyCap: Number(p.monthly_cap),
        currencySymbol: p.currency_symbol,
        avatarUrl: p.avatar_url || '',
      },
      expenses: eRes.rows.map((r) => ({
        id: r.id,
        title: r.title,
        amount: Number(r.amount),
        category: r.category,
        date: new Date(r.date).toISOString(),
        note: r.note,
        splitFriendIds: Array.isArray(r.split_friend_ids) ? r.split_friend_ids : [],
        paidByMe: Boolean(r.paid_by_me),
        receiptUrl: r.receipt_url || '',
        groupId: r.group_id || '',
        groupName: r.group_name || '',
      })),
      friends: fRes.rows.map((r) => ({
        id: r.id,
        name: r.name,
        initials: r.initials,
        netBalance: Number(r.net_balance),
        avatarUrl: r.avatar_url || '',
      })),
      groups: gRes.rows.map((r) => ({
        id: r.id,
        name: r.name,
        memberCount: Number(r.member_count),
        settledCount: Number(r.settled_count),
        netBalance: Number(r.net_balance),
        memberIds: Array.isArray(r.member_ids) ? r.member_ids : [],
        adminName: r.admin_name || 'You',
        avatarUrl: r.avatar_url || '',
      })),
      goals: goalRes.rows.map((r) => ({
        id: r.id,
        title: r.title,
        savedAmount: Number(r.saved_amount),
        targetAmount: Number(r.target_amount),
      })),
    };
  }

  async updateProfile({ name, email, monthlyCap, currencySymbol }) {
    const state = await this.getState();
    const updated = {
      name: name ?? state.profile.name,
      email: email ?? state.profile.email,
      monthlyCap: monthlyCap ?? state.profile.monthlyCap,
      currencySymbol: currencySymbol ?? state.profile.currencySymbol,
    };
    await this.pool.query(
      `UPDATE profiles SET name = $1, email = $2, monthly_cap = $3, currency_symbol = $4 WHERE id = 'default'`,
      [updated.name, updated.email, updated.monthlyCap, updated.currencySymbol],
    );
    return updated;
  }

  async addExpense({ title, amount, category, note, splitFriendIds, paidByMe, receiptUrl = '', groupId = '', groupName = '' }) {
    const id = `exp-${Date.now()}`;
    const date = new Date().toISOString();
    await this.pool.query(
      `INSERT INTO expenses (id, title, amount, category, date, note, split_friend_ids, paid_by_me, receipt_url, group_id, group_name)
       VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb, $8, $9, $10, $11)`,
      [id, title, amount, category, date, note, JSON.stringify(splitFriendIds), paidByMe, receiptUrl, groupId, groupName],
    );

    if (splitFriendIds.length > 0) {
      const share = amount / (splitFriendIds.length + 1);
      const delta = paidByMe ? share : -share;
      await this.pool.query(
        `UPDATE friends SET net_balance = ROUND((net_balance + $1)::numeric, 2) WHERE id = ANY($2::text[])`,
        [delta, splitFriendIds],
      );
    }

    const state = await this.getState();
    const expense = state.expenses.find((e) => e.id === id);
    return { expense, friends: state.friends };
  }

  async deleteExpense(id) {
    const res = await this.pool.query('DELETE FROM expenses WHERE id = $1', [id]);
    return res.rowCount > 0;
  }

  async addFriend({ id: givenId, name, initials }) {
    const id = givenId || `f-${Date.now()}`;
    await this.pool.query(
      `INSERT INTO friends (id, name, initials, net_balance)
       VALUES ($1, $2, $3, 0)
       ON CONFLICT (id) DO NOTHING`,
      [id, name, initials],
    );
    return { id, name, initials, netBalance: 0 };
  }

  async settleFriend(id) {
    const res = await this.pool.query(
      `UPDATE friends SET net_balance = 0 WHERE id = $1 RETURNING id, name, initials, net_balance`,
      [id],
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      name: r.name,
      initials: r.initials,
      netBalance: Number(r.net_balance),
    };
  }

  async addGroup({ id: givenId, name, memberCount, memberIds = [], adminName = 'You', avatarUrl = '' }) {
    const id = givenId || `g-${Date.now()}`;
    await this.pool.query(
      `INSERT INTO split_groups (id, name, member_count, settled_count, net_balance, member_ids, admin_name, avatar_url)
       VALUES ($1, $2, $3, 0, 0, $4::jsonb, $5, $6)
       ON CONFLICT (id) DO UPDATE SET
         name = EXCLUDED.name,
         member_count = EXCLUDED.member_count,
         member_ids = EXCLUDED.member_ids,
         avatar_url = CASE WHEN EXCLUDED.avatar_url <> '' THEN EXCLUDED.avatar_url ELSE split_groups.avatar_url END`,
      [id, name, memberCount, JSON.stringify(memberIds), adminName, avatarUrl],
    );
    return { id, name, memberCount, settledCount: 0, netBalance: 0, memberIds, adminName, avatarUrl };
  }

  async deleteGroup(id) {
    const res = await this.pool.query('DELETE FROM split_groups WHERE id = $1', [id]);
    await this.pool.query('DELETE FROM group_messages WHERE group_id = $1', [id]);
    return res.rowCount > 0;
  }

  async getGroupMessages(groupId) {
    const res = await this.pool.query(
      `SELECT id, group_id, sender_name, text, created_at
       FROM group_messages WHERE group_id = $1 ORDER BY created_at ASC`,
      [groupId],
    );
    return res.rows.map((r) => ({
      id: r.id,
      groupId: r.group_id,
      senderName: r.sender_name,
      text: r.text,
      createdAt: new Date(r.created_at).toISOString(),
    }));
  }

  async addGroupMessage({ groupId, senderName, text }) {
    const id = `msg-${Date.now()}`;
    const createdAt = new Date().toISOString();
    await this.pool.query(
      `INSERT INTO group_messages (id, group_id, sender_name, text, created_at)
       VALUES ($1, $2, $3, $4, $5)`,
      [id, groupId, senderName, text, createdAt],
    );
    return { id, groupId, senderName, text, createdAt };
  }

  async registerUser({ name, email, desiredUsername }) {
    const cleanEmail = String(email || '').trim().toLowerCase();
    const cleanName = String(name || 'User').trim() || 'User';
    if (!cleanEmail) return { conflict: false, user: null };

    const existing = await this.pool.query(
      `SELECT id, email, name, username FROM app_users WHERE email = $1`,
      [cleanEmail],
    );

    let handle = String(desiredUsername || '')
      .trim()
      .toLowerCase()
      .replace(/^@+/, '')
      .replace(/[^a-z0-9_]/g, '');

    if (handle) {
      const taken = await this.pool.query(
        `SELECT email FROM app_users WHERE username = $1 AND email <> $2`,
        [handle, cleanEmail],
      );
      if (taken.rowCount > 0) {
        return { conflict: true, user: existing.rows[0] || null };
      }
      if (existing.rowCount > 0) {
        const res = await this.pool.query(
          `UPDATE app_users SET username = $1, name = $2 WHERE email = $3
           RETURNING id, email, name, username`,
          [handle, cleanName, cleanEmail],
        );
        return { conflict: false, user: res.rows[0] };
      }
    } else if (existing.rowCount > 0) {
      return { conflict: false, user: existing.rows[0] };
    } else {
      const base = (cleanEmail.split('@')[0] || cleanName)
        .toLowerCase()
        .replace(/[^a-z0-9_]/g, '')
        .slice(0, 14) || 'user';
      const suffix = Math.floor(1000 + Math.random() * 9000);
      handle = `${base}_${suffix}`;
    }

    const id = `u-${Date.now()}`;
    const res = await this.pool.query(
      `INSERT INTO app_users (id, email, name, username)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (email) DO UPDATE SET name = EXCLUDED.name
       RETURNING id, email, name, username`,
      [id, cleanEmail, cleanName, handle],
    );
    return { conflict: false, user: res.rows[0] };
  }

  async searchUsers(query) {
    const q = String(query || '').trim().toLowerCase().replace(/^@+/, '');
    if (!q) return [];
    const like = `%${q}%`;
    const res = await this.pool.query(
      `SELECT id, name, username, email, avatar_url AS "avatarUrl"
       FROM app_users
       WHERE username ILIKE $1 OR name ILIKE $1 OR email ILIKE $1
       ORDER BY username ASC
       LIMIT 8`,
      [like],
    );
    return res.rows;
  }

  async updateUserAvatar({ email, avatarUrl }) {
    const cleanEmail = String(email || '').trim().toLowerCase();
    if (!cleanEmail || !avatarUrl) return;
    await this.pool.query(
      `UPDATE app_users SET avatar_url = $1 WHERE email = $2`,
      [avatarUrl, cleanEmail],
    );
  }

  async getAvatarsByNames(names) {
    if (!Array.isArray(names) || names.length === 0) return {};
    const lowerNames = names.map((n) => String(n).trim().toLowerCase()).filter(Boolean);
    if (lowerNames.length === 0) return {};
    const res = await this.pool.query(
      `SELECT LOWER(name) AS key, LOWER(username) AS uname, avatar_url AS "avatarUrl"
       FROM app_users
       WHERE avatar_url <> '' AND (LOWER(name) = ANY($1::text[]) OR LOWER(username) = ANY($1::text[]))`,
      [lowerNames],
    );
    const map = {};
    for (const r of res.rows) {
      map[r.key] = r.avatarUrl;
      map[r.uname] = r.avatarUrl;
    }
    return map;
  }

  async isUsernameAvailable(username, email) {
    const handle = String(username || '')
      .trim()
      .toLowerCase()
      .replace(/^@+/, '')
      .replace(/[^a-z0-9_]/g, '');
    if (handle.length < 3) return false;
    const cleanEmail = String(email || '').trim().toLowerCase();
    const res = await this.pool.query(
      `SELECT 1 FROM app_users WHERE username = $1 AND email <> $2 LIMIT 1`,
      [handle, cleanEmail],
    );
    return res.rowCount === 0;
  }

  async addGoal({ title, targetAmount }) {
    const id = `goal-${Date.now()}`;
    await this.pool.query(
      `INSERT INTO goals (id, title, saved_amount, target_amount)
       VALUES ($1, $2, 0, $3)`,
      [id, title, targetAmount],
    );
    return { id, title, savedAmount: 0, targetAmount };
  }

  async topUpGoal(id, delta) {
    const res = await this.pool.query(
      `UPDATE goals
       SET saved_amount = LEAST(target_amount, saved_amount + $2)
       WHERE id = $1
       RETURNING id, title, saved_amount, target_amount`,
      [id, delta],
    );
    if (res.rowCount === 0) return null;
    const r = res.rows[0];
    return {
      id: r.id,
      title: r.title,
      savedAmount: Number(r.saved_amount),
      targetAmount: Number(r.target_amount),
    };
  }
}
