const express = require('express');
const { store } = require('../repositories/store');
const {
  hashPassword,
  verifyPassword,
  signToken,
  requireAuth,
  requireRole,
} = require('../middleware/auth');

const router = express.Router();

const SELF_REGISTER_ROLES = ['owner', 'workshop', 'driver'];
const ALL_ROLES = ['owner', 'workshop', 'driver', 'admin'];

function sanitizeUser(user) {
  if (!user) return null;
  const safe = { ...user };
  delete safe.passwordHash;
  return safe;
}

router.get('/demo-accounts', (req, res) => {
  res.json({
    password: 'password123',
    accounts: [
      { role: 'owner', label: 'Vehicle Owner', email: 'owner@smartautocare.pk' },
      { role: 'workshop', label: 'Workshop Manager', email: 'workshop@smartautocare.pk' },
      { role: 'driver', label: 'Driver', email: 'driver@smartautocare.pk' },
      { role: 'admin', label: 'Administrator', email: 'admin@smartautocare.pk' },
    ],
  });
});

router.post('/register', async (req, res, next) => {
  try {
    const {
      name,
      email,
      password,
      phone = '+92-300-0000000',
      role = 'owner',
      workshopName,
      workshopLocation,
    } = req.body || {};

    if (!name || !email || !password) {
      return res.status(400).json({ error: 'name, email, and password are required.' });
    }
    if (String(password).length < 6) {
      return res.status(400).json({ error: 'Password must be at least 6 characters.' });
    }
    if (!SELF_REGISTER_ROLES.includes(role)) {
      return res.status(403).json({
        error: `Self-registration is allowed only for: ${SELF_REGISTER_ROLES.join(', ')}.`,
      });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const existingUsers = await store.list('users');
    if (existingUsers.some((u) => (u.email || '').toLowerCase() === normalizedEmail)) {
      return res.status(409).json({ error: 'An account with this email already exists.' });
    }

    let workshopId = null;
    if (role === 'workshop') {
      const ws = await store.create(
        'workshops',
        {
          name: String(workshopName || `${name} Auto Workshop`).trim(),
          location: String(workshopLocation || 'Rawalpindi').trim(),
          city: 'Rawalpindi',
          phone: String(phone).trim(),
          rating: 4.5,
          verified: false, // Requires Admin approval!
          openHours: '09:00 AM - 08:00 PM',
          services: ['General Service', 'Oil Change', 'Brake Service'],
        },
        'ws'
      );
      workshopId = ws.id;
    }

    const created = await store.create(
      'users',
      {
        name: String(name).trim(),
        email: normalizedEmail,
        phone: String(phone).trim(),
        role,
        workshopId,
        active: true,
        passwordHash: hashPassword(password),
      },
      'user'
    );

    const safeUser = sanitizeUser(created);
    const token = signToken(safeUser);
    return res.status(201).json({ token, user: safeUser });
  } catch (err) {
    return next(err);
  }
});

router.post('/login', async (req, res, next) => {
  try {
    const { email, password } = req.body || {};
    if (!email || !password) {
      return res.status(400).json({ error: 'Email and password are required.' });
    }

    const normalizedEmail = String(email).trim().toLowerCase();
    const users = await store.list('users');
    const user = users.find((u) => (u.email || '').toLowerCase() === normalizedEmail);

    if (!user || !verifyPassword(password, user.passwordHash)) {
      return res.status(401).json({ error: 'Invalid email or password.' });
    }
    if (user.active === false) {
      return res.status(403).json({ error: 'This account has been suspended by an administrator.' });
    }

    const safeUser = sanitizeUser(user);
    const token = signToken(safeUser);
    return res.json({ token, user: safeUser });
  } catch (err) {
    return next(err);
  }
});

router.get('/me', requireAuth, async (req, res, next) => {
  try {
    const user = await store.getById('users', req.user.id);
    if (!user) {
      return res.status(404).json({ error: 'User profile not found.' });
    }
    return res.json({ user: sanitizeUser(user) });
  } catch (err) {
    return next(err);
  }
});

router.get('/users', requireRole('admin'), async (req, res, next) => {
  try {
    const users = (await store.list('users')).map(sanitizeUser);
    return res.json({ count: users.length, users });
  } catch (err) {
    return next(err);
  }
});

router.patch('/users/:id/role', requireRole('admin'), async (req, res, next) => {
  try {
    const { role, active } = req.body || {};
    const patch = {};
    if (role !== undefined) {
      if (!ALL_ROLES.includes(role)) {
        return res.status(400).json({ error: `Role must be one of: ${ALL_ROLES.join(', ')}` });
      }
      patch.role = role;
    }
    if (active !== undefined) {
      patch.active = Boolean(active);
    }

    const updated = await store.update('users', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'User not found.' });
    }
    return res.json({ user: sanitizeUser(updated) });
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
