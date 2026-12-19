import 'dotenv/config';
import cors from 'cors';
import express from 'express';
import { readDb, writeDb } from './store.js';

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json());

// Render health check endpoint
app.get('/health', (_req, res) => {
  res.json({ ok: true, service: 'expense-split-backend', timestamp: new Date().toISOString() });
});

app.get('/api/state', (_req, res) => {
  const db = readDb();
  res.json(db);
});

app.post('/api/auth/signup', (req, res) => {
  const { name, email } = req.body ?? {};
  if (!email) {
    return res.status(400).json({ error: 'Email is required' });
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

app.post('/api/auth/login', (req, res) => {
  const { email } = req.body ?? {};
  if (!email) {
    return res.status(400).json({ error: 'Email is required' });
  }
  const db = readDb();
  db.profile.email = String(email).trim();
  writeDb(db);
  return res.json({ profile: db.profile });
});

app.patch('/api/profile', (req, res) => {
  const { monthlyCap, currencySymbol, name } = req.body ?? {};
  const db = readDb();
  if (typeof monthlyCap === 'number' && monthlyCap > 0) {
    db.profile.monthlyCap = monthlyCap;
  }
  if (typeof currencySymbol === 'string' && currencySymbol.trim()) {
    db.profile.currencySymbol = currencySymbol.trim();
  }
  if (typeof name === 'string' && name.trim()) {
    db.profile.name = name.trim();
  }
  writeDb(db);
  res.json({ profile: db.profile });
});

app.get('/api/expenses', (_req, res) => {
  const db = readDb();
  res.json({ expenses: db.expenses });
});

app.post('/api/expenses', (req, res) => {
  const { title, amount, category = 'other', note = '', splitFriendIds = [], paidByMe = true } =
    req.body ?? {};

  const numericAmount = Number(amount);
  if (!Number.isFinite(numericAmount) || numericAmount <= 0) {
    return res.status(400).json({ error: 'Valid positive amount is required' });
  }

  const db = readDb();
  const friendIds = Array.isArray(splitFriendIds) ? splitFriendIds.map(String) : [];
  const expense = {
    id: `exp-${Date.now()}`,
    title: (title && String(title).trim()) || String(category),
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

app.delete('/api/expenses/:id', (req, res) => {
  const db = readDb();
  const before = db.expenses.length;
  db.expenses = db.expenses.filter((e) => e.id !== req.params.id);
  if (db.expenses.length === before) {
    return res.status(404).json({ error: 'Expense not found' });
  }
  writeDb(db);
  return res.json({ ok: true });
});

app.post('/api/splits/friends', (req, res) => {
  const { name } = req.body ?? {};
  const trimmed = String(name || '').trim();
  if (!trimmed) {
    return res.status(400).json({ error: 'Friend name is required' });
  }
  const parts = trimmed.split(/\s+/);
  const initials =
    parts.length >= 2
      ? `${parts[0][0]}${parts[parts.length - 1][0]}`.toUpperCase()
      : trimmed.slice(0, 2).toUpperCase();

  const db = readDb();
  const friend = {
    id: `f-${Date.now()}`,
    name: trimmed,
    initials,
    netBalance: 0,
  };
  db.friends.push(friend);
  writeDb(db);
  return res.status(201).json({ friend });
});

app.post('/api/splits/friends/:id/settle', (req, res) => {
  const db = readDb();
  const idx = db.friends.findIndex((f) => f.id === req.params.id);
  if (idx === -1) {
    return res.status(404).json({ error: 'Friend not found' });
  }
  db.friends[idx].netBalance = 0;
  writeDb(db);
  return res.json({ friend: db.friends[idx] });
});

app.post('/api/splits/groups', (req, res) => {
  const { name, memberCount = 3 } = req.body ?? {};
  const trimmed = String(name || '').trim();
  if (!trimmed) {
    return res.status(400).json({ error: 'Group name is required' });
  }
  const db = readDb();
  const group = {
    id: `g-${Date.now()}`,
    name: trimmed,
    memberCount: Math.max(2, Math.min(20, Number(memberCount) || 3)),
    settledCount: 0,
    netBalance: 0,
  };
  db.groups.push(group);
  writeDb(db);
  return res.status(201).json({ group });
});

app.post('/api/ai/coach', async (req, res) => {
  const { prompt } = req.body ?? {};
  if (!prompt || !String(prompt).trim()) {
    return res.status(400).json({ error: 'Prompt is required' });
  }

  const db = readDb();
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

app.listen(PORT, () => {
  console.log(`Expense & Split backend listening on port ${PORT}`);
});
