const express = require('express');
const { store } = require('../repositories/store');

const router = express.Router();

router.get('/', async (req, res, next) => {
  try {
    const reminders = await store.list('reminders');
    res.json({ count: reminders.length, reminders });
  } catch (err) {
    next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    const {
      vehicleId = null,
      vehicleLabel,
      title,
      dueMileage = 0,
      dueDate,
      priority = 'Medium',
    } = req.body || {};

    if (!vehicleLabel || !title || !dueDate) {
      return res.status(400).json({ error: 'vehicleLabel, title, and dueDate are required.' });
    }

    const reminder = await store.create(
      'reminders',
      {
        vehicleId,
        vehicleLabel: String(vehicleLabel).trim(),
        title: String(title).trim(),
        dueMileage: Number(dueMileage) || 0,
        dueDate: String(dueDate).trim(),
        priority: String(priority).trim(),
        completed: false,
      },
      'rem'
    );

    return res.status(201).json(reminder);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id', async (req, res, next) => {
  try {
    const patch = {};
    if (req.body && req.body.completed !== undefined) {
      patch.completed = Boolean(req.body.completed);
    }
    if (req.body && req.body.priority !== undefined) {
      patch.priority = String(req.body.priority);
    }
    const updated = await store.update('reminders', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'Reminder not found' });
    }
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
