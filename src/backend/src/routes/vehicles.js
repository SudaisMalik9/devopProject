const express = require('express');
const { store } = require('../repositories/store');

const router = express.Router();

router.get('/', async (req, res, next) => {
  try {
    let vehicles = await store.list('vehicles');
    const { ownerId, search } = req.query;

    if (ownerId) {
      vehicles = vehicles.filter((v) => v.ownerId === ownerId);
    }
    if (search) {
      const q = String(search).toLowerCase();
      vehicles = vehicles.filter(
        (v) =>
          (v.registrationNumber || '').toLowerCase().includes(q) ||
          (v.make || '').toLowerCase().includes(q) ||
          (v.model || '').toLowerCase().includes(q)
      );
    }

    res.json({ count: vehicles.length, vehicles });
  } catch (err) {
    next(err);
  }
});

router.get('/:id', async (req, res, next) => {
  try {
    const vehicle = await store.getById('vehicles', req.params.id);
    if (!vehicle) {
      return res.status(404).json({ error: 'Vehicle not found' });
    }
    return res.json(vehicle);
  } catch (err) {
    return next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    const {
      registrationNumber,
      make,
      model,
      year,
      type = 'Car',
      fuelType = 'Petrol',
      transmission = 'Automatic',
      mileage = 0,
      color = 'White',
      ownerId = 'owner-sudais',
      ownerName = 'Vehicle Owner',
    } = req.body || {};

    if (!registrationNumber || !make || !model || !year) {
      return res.status(400).json({
        error: 'registrationNumber, make, model, and year are required fields.',
      });
    }

    const numericYear = Number(year);
    const numericMileage = Number(mileage);

    if (Number.isNaN(numericYear) || numericYear < 1980 || numericYear > new Date().getFullYear() + 2) {
      return res.status(400).json({ error: 'Invalid manufacturing year.' });
    }
    if (Number.isNaN(numericMileage) || numericMileage < 0) {
      return res.status(400).json({ error: 'Mileage must be a non-negative number.' });
    }

    const vehicle = await store.create(
      'vehicles',
      {
        ownerId: String(ownerId).trim(),
        ownerName: String(ownerName).trim(),
        registrationNumber: String(registrationNumber).trim().toUpperCase(),
        make: String(make).trim(),
        model: String(model).trim(),
        year: numericYear,
        type: String(type).trim(),
        fuelType: String(fuelType).trim(),
        transmission: String(transmission).trim(),
        mileage: numericMileage,
        nextServiceMileage: numericMileage + 5000,
        color: String(color).trim(),
      },
      'veh'
    );

    return res.status(201).json(vehicle);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id', async (req, res, next) => {
  try {
    const allowed = ['mileage', 'nextServiceMileage', 'color', 'fuelType', 'transmission'];
    const patch = {};
    for (const key of allowed) {
      if (req.body && req.body[key] !== undefined) {
        patch[key] = req.body[key];
      }
    }

    if (patch.mileage !== undefined) {
      const m = Number(patch.mileage);
      if (Number.isNaN(m) || m < 0) {
        return res.status(400).json({ error: 'Mileage must be a non-negative number.' });
      }
      patch.mileage = m;
    }

    const updated = await store.update('vehicles', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'Vehicle not found' });
    }
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const removed = await store.remove('vehicles', req.params.id);
    if (!removed) {
      return res.status(404).json({ error: 'Vehicle not found' });
    }
    return res.status(204).send();
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
