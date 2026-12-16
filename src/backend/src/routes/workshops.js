const express = require('express');
const { store } = require('../repositories/store');

const router = express.Router();

router.get('/', async (req, res, next) => {
  try {
    let workshops = await store.list('workshops');
    const { search, service } = req.query;

    if (search) {
      const q = String(search).toLowerCase();
      workshops = workshops.filter(
        (w) =>
          (w.name || '').toLowerCase().includes(q) ||
          (w.location || '').toLowerCase().includes(q) ||
          (w.city || '').toLowerCase().includes(q)
      );
    }

    if (service) {
      const svc = String(service).toLowerCase();
      workshops = workshops.filter((w) =>
        Array.isArray(w.services) && w.services.some((s) => s.toLowerCase().includes(svc))
      );
    }

    res.json({ count: workshops.length, workshops });
  } catch (err) {
    next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    const {
      name,
      location,
      city = 'Rawalpindi',
      phone = '+92-51-555-0199',
      rating = 4.5,
      verified = true,
      openHours = '09:00 AM - 08:00 PM',
      services = ['General Service', 'Oil Change'],
    } = req.body || {};

    if (!name || !location) {
      return res.status(400).json({ error: 'Workshop name and location are required.' });
    }

    const workshop = await store.create(
      'workshops',
      {
        name: String(name).trim(),
        location: String(location).trim(),
        city: String(city).trim(),
        phone: String(phone).trim(),
        rating: Number(rating) || 4.5,
        verified: Boolean(verified),
        openHours: String(openHours).trim(),
        services: Array.isArray(services) ? services : [String(services)],
      },
      'ws'
    );

    return res.status(201).json(workshop);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id', async (req, res, next) => {
  try {
    const allowed = ['name', 'location', 'phone', 'rating', 'verified', 'openHours', 'services'];
    const patch = {};
    for (const key of allowed) {
      if (req.body && req.body[key] !== undefined) {
        patch[key] = req.body[key];
      }
    }
    const updated = await store.update('workshops', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'Workshop not found' });
    }
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
