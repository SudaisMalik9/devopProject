const express = require('express');
const { store } = require('../repositories/store');

const router = express.Router();

const VALID_STATUSES = ['Pending', 'Confirmed', 'Picked Up', 'In Progress', 'Completed', 'Cancelled'];

router.get('/', async (req, res, next) => {
  try {
    let bookings = await store.list('bookings');
    const { status, workshopId, driver, ownerName } = req.query;

    if (status) {
      bookings = bookings.filter((b) => (b.status || '').toLowerCase() === String(status).toLowerCase());
    }
    if (workshopId) {
      bookings = bookings.filter((b) => b.workshopId === workshopId);
    }
    if (driver) {
      bookings = bookings.filter((b) => (b.assignedDriver || '').toLowerCase().includes(String(driver).toLowerCase()));
    }
    if (ownerName) {
      bookings = bookings.filter((b) => (b.ownerName || '').toLowerCase().includes(String(ownerName).toLowerCase()));
    }

    res.json({ count: bookings.length, bookings });
  } catch (err) {
    next(err);
  }
});

router.post('/', async (req, res, next) => {
  try {
    const {
      vehicleId,
      vehicleLabel,
      ownerName = 'Vehicle Owner',
      workshopId,
      workshopName,
      workshopLocation = 'Rawalpindi',
      serviceType,
      date,
      timeSlot,
      remarks = '',
      pickupLocation = 'Customer Address, Rawalpindi',
      estimatedCost = 6500,
    } = req.body || {};

    if (!vehicleLabel || !workshopName || !serviceType || !date || !timeSlot) {
      return res.status(400).json({
        error: 'vehicleLabel, workshopName, serviceType, date, and timeSlot are required.',
      });
    }

    const booking = await store.create(
      'bookings',
      {
        vehicleId: vehicleId || null,
        vehicleLabel: String(vehicleLabel).trim(),
        ownerName: String(ownerName).trim(),
        workshopId: workshopId || null,
        workshopName: String(workshopName).trim(),
        workshopLocation: String(workshopLocation).trim(),
        serviceType: String(serviceType).trim(),
        date: String(date).trim(),
        timeSlot: String(timeSlot).trim(),
        remarks: String(remarks).trim(),
        status: 'Pending',
        assignedDriver: 'Unassigned',
        pickupLocation: String(pickupLocation).trim(),
        estimatedCost: Number(estimatedCost) || 6500,
        invoiceStatus: 'Pending',
      },
      'bk'
    );

    return res.status(201).json(booking);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id/status', async (req, res, next) => {
  try {
    const { status, assignedDriver, estimatedCost, invoiceStatus, remarks } = req.body || {};
    const patch = {};

    if (status !== undefined) {
      if (!VALID_STATUSES.includes(status)) {
        return res.status(400).json({
          error: `Invalid status. Allowed values: ${VALID_STATUSES.join(', ')}`,
        });
      }
      patch.status = status;
      if (status === 'Completed' && !invoiceStatus) {
        patch.invoiceStatus = 'Issued';
      }
    }

    if (assignedDriver !== undefined) patch.assignedDriver = String(assignedDriver).trim();
    if (estimatedCost !== undefined) patch.estimatedCost = Number(estimatedCost);
    if (invoiceStatus !== undefined) patch.invoiceStatus = String(invoiceStatus).trim();
    if (remarks !== undefined) patch.remarks = String(remarks).trim();

    const updated = await store.update('bookings', req.params.id, patch);
    if (!updated) {
      return res.status(404).json({ error: 'Booking not found' });
    }
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

router.delete('/:id', async (req, res, next) => {
  try {
    const removed = await store.remove('bookings', req.params.id);
    if (!removed) {
      return res.status(404).json({ error: 'Booking not found' });
    }
    return res.status(204).send();
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
