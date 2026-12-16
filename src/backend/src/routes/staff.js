const express = require('express');
const { store } = require('../repositories/store');
const { requireAuth, requireRole } = require('../middleware/auth');

const router = express.Router();

router.get('/', requireAuth, async (req, res, next) => {
  try {
    let staff = await store.list('staff');
    if (req.user.role === 'workshop' && req.user.workshopId) {
      staff = staff.filter((s) => s.workshopId === req.user.workshopId);
    } else if (req.query.workshopId) {
      staff = staff.filter((s) => s.workshopId === req.query.workshopId);
    }
    return res.json({ count: staff.length, staff });
  } catch (err) {
    return next(err);
  }
});

router.post('/', requireRole('workshop', 'admin'), async (req, res, next) => {
  try {
    const {
      name,
      role = 'Mechanic',
      phone = '+92-300-0000000',
      specialty = 'General Maintenance',
      workshopId,
    } = req.body || {};

    if (!name) {
      return res.status(400).json({ error: 'Staff member name is required.' });
    }

    const member = await store.create(
      'staff',
      {
        workshopId: req.user.workshopId || workshopId || 'ws-2001',
        name: String(name).trim(),
        role: String(role).trim(),
        phone: String(phone).trim(),
        specialty: String(specialty).trim(),
        status: 'Available',
      },
      'stf'
    );

    return res.status(201).json(member);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id', requireRole('workshop', 'admin'), async (req, res, next) => {
  try {
    const allowed = ['status', 'role', 'specialty', 'phone'];
    const patch = {};
    for (const key of allowed) {
      if (req.body && req.body[key] !== undefined) {
        patch[key] = String(req.body[key]).trim();
      }
    }
    const updated = await store.update('staff', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'Staff member not found.' });
    }
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
