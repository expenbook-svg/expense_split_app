import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const DATA_DIR = path.join(__dirname, '..', 'data');
const DB_PATH = path.join(DATA_DIR, 'db.json');

function createSeedState() {
  const now = Date.now();
  return {
    profile: {
      name: 'Maya Chen',
      email: 'maya.chen@veloce.app',
      monthlyCap: 2400,
      currencySymbol: '$',
    },
    expenses: [
      {
        id: 'exp-1',
        title: 'Blue Bottle Coffee',
        amount: 7.45,
        category: 'food',
        date: new Date(now - 2 * 3600 * 1000).toISOString(),
        note: 'Morning oat latte',
        splitFriendIds: [],
        paidByMe: true,
      },
      {
        id: 'exp-2',
        title: "Trader Joe's Market",
        amount: 64.2,
        category: 'groceries',
        date: new Date(now - 24 * 3600 * 1000).toISOString(),
        note: 'Weekly groceries',
        splitFriendIds: [],
        paidByMe: true,
      },
      {
        id: 'exp-3',
        title: 'SoHo Bistro Dinner',
        amount: 128.4,
        category: 'dining',
        date: new Date(now - 29 * 3600 * 1000).toISOString(),
        note: 'Split 3 ways with Liam & Noah',
        splitFriendIds: ['f-liam', 'f-noah'],
        paidByMe: true,
      },
      {
        id: 'exp-4',
        title: 'Uber City Ride',
        amount: 22.8,
        category: 'travel',
        date: new Date(now - 48 * 3600 * 1000).toISOString(),
        note: '',
        splitFriendIds: [],
        paidByMe: true,
      },
    ],
    friends: [
      { id: 'f-liam', name: 'Liam', initials: 'LM', netBalance: 142.0 },
      { id: 'f-zoe', name: 'Zoe', initials: 'ZK', netBalance: -64.0 },
      { id: 'f-noah', name: 'Noah', initials: 'NK', netBalance: 106.5 },
    ],
    groups: [
      {
        id: 'g-trip',
        name: 'Weekend Trip',
        memberCount: 4,
        settledCount: 3,
        netBalance: 142.0,
      },
      {
        id: 'g-flat',
        name: 'Shared Flat',
        memberCount: 3,
        settledCount: 1,
        netBalance: -64.0,
      },
    ],
  };
}

export function readDb() {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
  if (!fs.existsSync(DB_PATH)) {
    const seed = createSeedState();
    fs.writeFileSync(DB_PATH, JSON.stringify(seed, null, 2), 'utf-8');
    return seed;
  }
  try {
    return JSON.parse(fs.readFileSync(DB_PATH, 'utf-8'));
  } catch {
    const seed = createSeedState();
    fs.writeFileSync(DB_PATH, JSON.stringify(seed, null, 2), 'utf-8');
    return seed;
  }
}

export function writeDb(data) {
  if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
  }
  fs.writeFileSync(DB_PATH, JSON.stringify(data, null, 2), 'utf-8');
}
