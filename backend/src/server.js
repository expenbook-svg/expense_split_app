import 'dotenv/config';
import cors from 'cors';
import express from 'express';
import { PgStore } from './pg_store.js';
import { readDb, writeDb } from './store.js';

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json({ limit: '8mb' }));

let pgStore = null;
if (process.env.DATABASE_URL) {
  pgStore = new PgStore(process.env.DATABASE_URL);
  await pgStore.init();
  console.log('Connected to Supabase PostgreSQL');
} else {
  console.log('DATABASE_URL not set; using local JSON store');
}

app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'expense-split-backend',
    storage: pgStore ? 'postgres' : 'json',
    timestamp: new Date().toISOString(),
  });
});

app.get('/api/state', async (_req, res) => {
  const state = pgStore ? await pgStore.getState() : readDb();
  res.json(state);
});

app.post('/api/auth/signup', async (req, res) => {
  const { name, email } = req.body ?? {};
  if (!email) {
    return res.status(400).json({ error: 'Email is required' });
  }
  if (pgStore) {
    const profile = await pgStore.updateProfile({
      name: name ? String(name).trim() : undefined,
      email: String(email).trim(),
    });
    return res.status(201).json({ profile });
  }
  const db = readDb();
  db.profile = {
    ...db.profile,
    name: (name && String(name).trim()) || db.profile.name,
    email: String(email).trim(),
  };
  writeDb(db);
  return res.status(201).json({ profile: db.profile });
});

app.post('/api/auth/login', async (req, res) => {
  const { email } = req.body ?? {};
  if (!email) {
    return res.status(400).json({ error: 'Email is required' });
  }
  if (pgStore) {
    const profile = await pgStore.updateProfile({ email: String(email).trim() });
    return res.json({ profile });
  }
  const db = readDb();
  db.profile.email = String(email).trim();
  writeDb(db);
  return res.json({ profile: db.profile });
});

app.patch('/api/profile', async (req, res) => {
  const { monthlyCap, currencySymbol, name } = req.body ?? {};
  if (pgStore) {
    const profile = await pgStore.updateProfile({
      monthlyCap: typeof monthlyCap === 'number' && monthlyCap > 0 ? monthlyCap : undefined,
      currencySymbol:
        typeof currencySymbol === 'string' && currencySymbol.trim()
          ? currencySymbol.trim()
          : undefined,
      name: typeof name === 'string' && name.trim() ? name.trim() : undefined,
    });
    return res.json({ profile });
  }
  const db = readDb();
  if (typeof monthlyCap === 'number' && monthlyCap > 0) db.profile.monthlyCap = monthlyCap;
  if (typeof currencySymbol === 'string' && currencySymbol.trim()) {
    db.profile.currencySymbol = currencySymbol.trim();
  }
  if (typeof name === 'string' && name.trim()) db.profile.name = name.trim();
  writeDb(db);
  return res.json({ profile: db.profile });
});

app.get('/api/expenses', async (_req, res) => {
  const state = pgStore ? await pgStore.getState() : readDb();
  res.json({ expenses: state.expenses });
});

app.post('/api/expenses', async (req, res) => {
  const {
    title,
    amount,
    category = 'other',
    note = '',
    splitFriendIds = [],
    paidByMe = true,
    receiptUrl = '',
    groupId = '',
    groupName = '',
  } = req.body ?? {};

  const numericAmount = Number(amount);
  if (!Number.isFinite(numericAmount) || numericAmount <= 0) {
    return res.status(400).json({ error: 'Valid positive amount is required' });
  }

  const friendIds = Array.isArray(splitFriendIds) ? splitFriendIds.map(String) : [];
  const cleanTitle = (title && String(title).trim()) || String(category);

  if (pgStore) {
    const created = await pgStore.addExpense({
      title: cleanTitle,
      amount: numericAmount,
      category: String(category),
      note: String(note || ''),
      splitFriendIds: friendIds,
      paidByMe: Boolean(paidByMe),
      receiptUrl: String(receiptUrl || ''),
      groupId: String(groupId || ''),
      groupName: String(groupName || ''),
    });
    return res.status(201).json(created);
  }

  const db = readDb();
  const expense = {
    id: `exp-${Date.now()}`,
    title: cleanTitle,
    amount: numericAmount,
    category: String(category),
    date: new Date().toISOString(),
    note: String(note || ''),
    splitFriendIds: friendIds,
    paidByMe: Boolean(paidByMe),
  };
  db.expenses.unshift(expense);
  if (friendIds.length > 0) {
    const share = numericAmount / (friendIds.length + 1);
    db.friends = db.friends.map((friend) => {
      if (!friendIds.includes(friend.id)) return friend;
      const delta = expense.paidByMe ? share : -share;
      return { ...friend, netBalance: Number((friend.netBalance + delta).toFixed(2)) };
    });
  }
  writeDb(db);
  return res.status(201).json({ expense, friends: db.friends });
});

app.delete('/api/expenses/:id', async (req, res) => {
  if (pgStore) {
    const deleted = await pgStore.deleteExpense(req.params.id);
    if (!deleted) return res.status(404).json({ error: 'Expense not found' });
    return res.json({ ok: true });
  }
  const db = readDb();
  const before = db.expenses.length;
  db.expenses = db.expenses.filter((e) => e.id !== req.params.id);
  if (db.expenses.length === before) return res.status(404).json({ error: 'Expense not found' });
  writeDb(db);
  return res.json({ ok: true });
});

app.post('/api/splits/friends', async (req, res) => {
  const { id, name } = req.body ?? {};
  const trimmed = String(name || '').trim();
  if (!trimmed) return res.status(400).json({ error: 'Friend name is required' });
  const parts = trimmed.split(/\s+/);
  const initials =
    parts.length >= 2
      ? `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase()
      : trimmed.slice(0, 2).toUpperCase();

  if (pgStore) {
    const friend = await pgStore.addFriend({
      id: id ? String(id) : undefined,
      name: trimmed,
      initials,
    });
    return res.status(201).json({ friend });
  }
  const db = readDb();
  const friend = { id: id || `f-${Date.now()}`, name: trimmed, initials, netBalance: 0 };
  db.friends.push(friend);
  writeDb(db);
  return res.status(201).json({ friend });
});

app.post('/api/splits/friends/:id/settle', async (req, res) => {
  if (pgStore) {
    const friend = await pgStore.settleFriend(req.params.id);
    if (!friend) return res.status(404).json({ error: 'Friend not found' });
    return res.json({ friend });
  }
  const db = readDb();
  const idx = db.friends.findIndex((f) => f.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Friend not found' });
  db.friends[idx].netBalance = 0;
  writeDb(db);
  return res.json({ friend: db.friends[idx] });
});

app.post('/api/splits/groups', async (req, res) => {
  const { id, name, memberCount = 3, memberIds = [], adminName = 'You', avatarUrl = '' } = req.body ?? {};
  const trimmed = String(name || '').trim();
  if (!trimmed) return res.status(400).json({ error: 'Group name is required' });
  const count = Math.max(2, Math.min(20, Number(memberCount) || 3));

  if (pgStore) {
    const group = await pgStore.addGroup({
      id: id ? String(id) : undefined,
      name: trimmed,
      memberCount: count,
      memberIds: Array.isArray(memberIds) ? memberIds : [],
      adminName: String(adminName || 'You'),
      avatarUrl: String(avatarUrl || ''),
    });
    return res.status(201).json({ group });
  }
  const db = readDb();
  const group = { id: id || `g-${Date.now()}`, name: trimmed, memberCount: count, settledCount: 0, netBalance: 0, memberIds, adminName, avatarUrl };
  db.groups.push(group);
  writeDb(db);
  return res.status(201).json({ group });
});

app.delete('/api/splits/groups/:id', async (req, res) => {
  if (pgStore) {
    await pgStore.deleteGroup(req.params.id);
    return res.json({ ok: true });
  }
  const db = readDb();
  db.groups = (db.groups || []).filter((g) => g.id !== req.params.id);
  writeDb(db);
  return res.json({ ok: true });
});

app.get('/api/groups/:id/messages', async (req, res) => {
  if (pgStore) {
    const messages = await pgStore.getGroupMessages(req.params.id);
    return res.json({ messages });
  }
  return res.json({ messages: [] });
});

app.post('/api/groups/:id/messages', async (req, res) => {
  const { senderName = 'You', text } = req.body ?? {};
  const trimmed = String(text || '').trim();
  if (!trimmed) return res.status(400).json({ error: 'Message text is required' });
  if (pgStore) {
    const message = await pgStore.addGroupMessage({
      groupId: req.params.id,
      senderName: String(senderName),
      text: trimmed,
    });
    return res.status(201).json({ message });
  }
  return res.status(201).json({
    message: { id: `msg-${Date.now()}`, groupId: req.params.id, senderName, text: trimmed, createdAt: new Date().toISOString() },
  });
});

app.post('/api/storage/upload', async (req, res) => {
  const { bucket, fileName, mimeType = 'image/jpeg', base64Data } = req.body ?? {};
  if (bucket !== 'receipts' && bucket !== 'avatars') {
    return res.status(400).json({ error: 'Bucket must be receipts or avatars' });
  }
  if (!base64Data || !fileName) {
    return res.status(400).json({ error: 'fileName and base64Data are required' });
  }

  const supabaseUrl = process.env.SUPABASE_URL || 'https://hmixsbizskmduydkqadu.supabase.co';
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!serviceKey) {
    return res.status(503).json({
      error: 'SUPABASE_SERVICE_ROLE_KEY is not configured on Render',
    });
  }

  const safeName = String(fileName).replace(/[^a-zA-Z0-9._-]/g, '_');
  const monthPrefix = new Date().toISOString().slice(0, 7);
  const objectPath = bucket === 'receipts' ? `${monthPrefix}/${Date.now()}_${safeName}` : `${Date.now()}_${safeName}`;
  const buffer = Buffer.from(String(base64Data), 'base64');

  try {
    const storageHeaders = {
      apikey: serviceKey,
      'Content-Type': String(mimeType),
      'x-upsert': 'true',
      ...(serviceKey.startsWith('sb_secret_')
          ? {}
          : { Authorization: `Bearer ${serviceKey}` }),
    };
    const uploadRes = await fetch(
      `${supabaseUrl}/storage/v1/object/${bucket}/${objectPath}`,
      {
        method: 'POST',
        headers: storageHeaders,
        body: buffer,
      },
    );
    if (!uploadRes.ok) {
      const errText = await uploadRes.text();
      return res.status(uploadRes.status).json({ error: errText });
    }
    const publicUrl = bucket === 'avatars'
      ? `${supabaseUrl}/storage/v1/object/public/avatars/${objectPath}`
      : `https://expense-split-backend-3h5w.onrender.com/api/storage/receipt?path=${encodeURIComponent(objectPath)}`;
    return res.status(201).json({ bucket, path: objectPath, publicUrl });
  } catch (err) {
    return res.status(502).json({ error: String(err) });
  }
});

app.get('/api/storage/receipt', async (req, res) => {
  const objectPath = String(req.query.path || '').trim();
  if (!objectPath) return res.status(400).json({ error: 'path is required' });
  const supabaseUrl = process.env.SUPABASE_URL || 'https://hmixsbizskmduydkqadu.supabase.co';
  const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!serviceKey) return res.status(503).json({ error: 'Storage key not configured' });

  try {
    const upstream = await fetch(`${supabaseUrl}/storage/v1/object/receipts/${objectPath}`, {
      headers: {
        apikey: serviceKey,
        ...(serviceKey.startsWith('sb_secret_') ? {} : { Authorization: `Bearer ${serviceKey}` }),
      },
    });
    if (!upstream.ok) return res.status(upstream.status).end();
    res.setHeader('Content-Type', upstream.headers.get('content-type') || 'image/jpeg');
    res.setHeader('Cache-Control', 'public, max-age=86400');
    const buf = Buffer.from(await upstream.arrayBuffer());
    return res.send(buf);
  } catch (err) {
    return res.status(502).json({ error: String(err) });
  }
});

app.post('/api/ai/coach', async (req, res) => {
  const { prompt } = req.body ?? {};
  if (!prompt || !String(prompt).trim()) {
    return res.status(400).json({ error: 'Prompt is required' });
  }

  const db = pgStore ? await pgStore.getState() : readDb();
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    const spent = db.expenses.reduce((sum, e) => sum + e.amount, 0);
    const remaining = Math.max(0, db.profile.monthlyCap - spent);
    return res.json({
      reply: `You have spent ${db.profile.currencySymbol}${spent.toFixed(2)} of your ${db.profile.currencySymbol}${db.profile.monthlyCap.toFixed(2)} cap, with ${db.profile.currencySymbol}${remaining.toFixed(2)} remaining.`,
      mode: 'server-fallback',
    });
  }

  try {
    const upstream = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${apiKey}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contents: [
            {
              role: 'user',
              parts: [
                {
                  text: `You are Veloce AI Coach. User budget cap: ${db.profile.currencySymbol}${db.profile.monthlyCap}. Question: ${prompt}`,
                },
              ],
            },
          ],
        }),
      },
    );
    const data = await upstream.json();
    const reply =
      data?.candidates?.[0]?.content?.parts?.[0]?.text?.trim() ||
      'Unable to generate AI insight right now.';
    return res.json({ reply, mode: 'gemini' });
  } catch (err) {
    return res.status(502).json({ error: String(err) });
  }
});

app.post('/api/users/register', async (req, res) => {
  const { name, email, username } = req.body ?? {};
  if (!email || !String(email).trim()) {
    return res.status(400).json({ error: 'email is required' });
  }
  if (!pgStore) {
    const base = String(email).split('@')[0].toLowerCase().replace(/[^a-z0-9_]/g, '') || 'user';
    const handle = String(username || `${base}_1001`).replace(/^@+/, '').toLowerCase();
    return res.json({ conflict: false, user: { id: 'local', name: name || 'User', email, username: handle } });
  }
  const result = await pgStore.registerUser({ name, email, desiredUsername: username });
  if (result.conflict) {
    return res.status(409).json({ error: 'Username already taken', conflict: true });
  }
  return res.json(result);
});

app.get('/api/users/search', async (req, res) => {
  const q = String(req.query.q || '').trim();
  if (!q || !pgStore) return res.json({ users: [] });
  const users = await pgStore.searchUsers(q);
  return res.json({ users });
});

app.get('/api/users/check', async (req, res) => {
  const username = String(req.query.username || '').trim();
  const email = String(req.query.email || '').trim();
  if (!username) return res.json({ available: false });
  if (!pgStore) return res.json({ available: username.length >= 3 });
  const available = await pgStore.isUsernameAvailable(username, email);
  return res.json({ available });
});

app.post('/api/users/avatar', async (req, res) => {
  const { email, avatarUrl } = req.body ?? {};
  if (!email || !avatarUrl) {
    return res.status(400).json({ error: 'email and avatarUrl are required' });
  }
  if (pgStore) {
    await pgStore.updateUserAvatar({ email, avatarUrl });
  }
  return res.json({ ok: true });
});

app.get('/api/users/avatars', async (req, res) => {
  const raw = String(req.query.names || '');
  const names = raw.split(',').map((s) => s.trim()).filter(Boolean);
  if (!pgStore || names.length === 0) return res.json({ avatars: {} });
  const avatars = await pgStore.getAvatarsByNames(names);
  return res.json({ avatars });
});

app.post('/api/goals', async (req, res) => {
  const { title, targetAmount = 1000 } = req.body ?? {};
  const trimmed = String(title || '').trim();
  if (!trimmed) return res.status(400).json({ error: 'Goal title is required' });
  const target = Number(targetAmount) > 0 ? Number(targetAmount) : 1000;
  if (pgStore) {
    const goal = await pgStore.addGoal({ title: trimmed, targetAmount: target });
    return res.status(201).json({ goal });
  }
  const db = readDb();
  db.goals = db.goals || [];
  const goal = { id: `goal-${Date.now()}`, title: trimmed, savedAmount: 0, targetAmount: target };
  db.goals.unshift(goal);
  writeDb(db);
  return res.status(201).json({ goal });
});

app.post('/api/goals/:id/topup', async (req, res) => {
  const delta = Number(req.body?.amount ?? 50);
  if (pgStore) {
    const goal = await pgStore.topUpGoal(req.params.id, delta);
    if (!goal) return res.status(404).json({ error: 'Goal not found' });
    return res.json({ goal });
  }
  const db = readDb();
  db.goals = db.goals || [];
  const idx = db.goals.findIndex((g) => g.id === req.params.id);
  if (idx === -1) return res.status(404).json({ error: 'Goal not found' });
  db.goals[idx].savedAmount = Math.min(db.goals[idx].targetAmount, db.goals[idx].savedAmount + delta);
  writeDb(db);
  return res.json({ goal: db.goals[idx] });
});

app.get('/invite', (req, res) => {
  const by = String(req.query.by || 'a friend').replace(/[<>]/g, '');
  const friend = String(req.query.friend || '').replace(/[<>]/g, '');
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.send(`<!doctype html>
<html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Join Expense & Split</title>
<style>body{font-family:system-ui,sans-serif;background:#111318;color:#e2e2e9;display:flex;align-items:center;justify-content:center;min-height:100vh;margin:0;padding:24px}
.card{max-width:400px;background:#1e2025;border:1px solid #3b4a42;border-radius:24px;padding:28px;text-align:center}
.pill{display:inline-block;background:#00e5a3;color:#003825;font-weight:700;padding:10px 20px;border-radius:999px;margin-top:16px;text-decoration:none}</style></head>
<body><div class="card"><h2>You're invited to Expense &amp; Split</h2>
<p>${friend ? `Hi ${friend}, ` : ''}<strong>@${by}</strong> invited you to split bills and track shared expenses together.</p>
<p style="color:#bacbbf;font-size:14px">Install Expense &amp; Split, sign in with Google, and search for <strong>@${by}</strong> to sync your splits.</p>
<span class="pill">Handle: @${by}</span></div></body></html>`);
});

app.listen(PORT, () => {
  console.log(`Expense & Split backend listening on port ${PORT}`);
});
