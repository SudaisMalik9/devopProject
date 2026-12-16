const express = require('express');
const { store } = require('../repositories/store');
const { optionalAuth } = require('../middleware/auth');

const router = express.Router();

const VALID_STATUSES = [
  'Pending',
  'Confirmed',
  'Driver Assigned',
  'Picked Up',
  'In Progress',
  'Quality Check',
  'Completed',
  'Cancelled',
];

router.get('/', optionalAuth, async (req, res, next) => {
  try {
    let bookings = await store.list('bookings');
    const { status, workshopId, driver, ownerName } = req.query;

    // Role-scoped filtering when authenticated
    if (req.user) {
      if (req.user.role === 'owner') {
        bookings = bookings.filter(
          (b) => !b.ownerId || b.ownerId === req.user.id
        );
      } else if (req.user.role === 'workshop' && req.user.workshopId) {
        bookings = bookings.filter((b) => b.workshopId === req.user.workshopId);
      } else if (req.user.role === 'driver') {
        const driverName = (req.user.name || '').toLowerCase();
        bookings = bookings.filter(
          (b) =>
            (b.assignedDriver || '').toLowerCase().includes(driverName) ||
            (req.user.workshopId && b.workshopId === req.user.workshopId)
        );
      }
    }

    if (status) {
      bookings = bookings.filter(
        (b) => (b.status || '').toLowerCase() === String(status).toLowerCase()
      );
    }
    if (workshopId) {
      bookings = bookings.filter((b) => b.workshopId === workshopId);
    }
    if (driver) {
      bookings = bookings.filter((b) =>
        (b.assignedDriver || '').toLowerCase().includes(String(driver).toLowerCase())
      );
    }
    if (ownerName) {
      bookings = bookings.filter((b) =>
        (b.ownerName || '').toLowerCase().includes(String(ownerName).toLowerCase())
      );
    }

    bookings.sort((a, b) =>
      String(b.updatedAt || b.createdAt || '').localeCompare(
        String(a.updatedAt || a.createdAt || '')
      )
    );

    res.json({ count: bookings.length, bookings });
  } catch (err) {
    next(err);
  }
});

router.post('/', optionalAuth, async (req, res, next) => {
  try {
    const {
      vehicleId,
      vehicleLabel,
      ownerName,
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

    const actorName = String(ownerName || req.user?.name || 'Vehicle Owner').trim();
    const now = new Date().toISOString();

    const booking = await store.create(
      'bookings',
      {
        ownerId: req.user?.id || 'user-owner-1',
        vehicleId: vehicleId || null,
        vehicleLabel: String(vehicleLabel).trim(),
        ownerName: actorName,
        workshopId: workshopId || 'ws-2001',
        workshopName: String(workshopName).trim(),
        workshopLocation: String(workshopLocation).trim(),
        serviceType: String(serviceType).trim(),
        date: String(date).trim(),
        timeSlot: String(timeSlot).trim(),
        remarks: String(remarks).trim(),
        status: 'Pending',
        assignedDriver: 'Unassigned',
        assignedMechanic: 'Unassigned',
        pickupLocation: String(pickupLocation).trim(),
        pickupMileage: null,
        inspectionNotes: '',
        estimatedCost: Number(estimatedCost) || 6500,
        invoiceItems: [
          {
            description: `${String(serviceType).trim()} Base Estimate`,
            cost: Number(estimatedCost) || 6500,
          },
        ],
        invoiceStatus: 'Pending',
        timeline: [
          {
            status: 'Pending',
            updatedBy: actorName,
            role: req.user?.role || 'owner',
            note: remarks ? String(remarks).trim() : 'Service booking created',
            timestamp: now,
          },
        ],
      },
      'bk'
    );

    return res.status(201).json(booking);
  } catch (err) {
    return next(err);
  }
});

router.patch('/:id/status', optionalAuth, async (req, res, next) => {
  try {
    const existing = await store.getById('bookings', req.params.id);
    if (!existing) {
      return res.status(404).json({ error: 'Booking not found' });
    }

    const {
      status,
      assignedDriver,
      assignedMechanic,
      estimatedCost,
      invoiceStatus,
      invoiceItems,
      inspectionNotes,
      pickupMileage,
      note,
      remarks,
    } = req.body || {};

    // RBAC enforcement when user is authenticated
    if (req.user) {
      if (req.user.role === 'owner' && status && status !== 'Cancelled') {
        return res.status(403).json({
          error: 'Vehicle owners can only cancel a booking. Workshop or driver must advance repair stages.',
        });
      }
      if (
        req.user.role === 'driver' &&
        status &&
        !['Picked Up', 'In Progress', 'Completed'].includes(status)
      ) {
        return res.status(403).json({
          error: 'Drivers can only update pickup/delivery stages (Picked Up, In Progress, Completed).',
        });
      }
    }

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
    if (assignedMechanic !== undefined) patch.assignedMechanic = String(assignedMechanic).trim();
    if (inspectionNotes !== undefined) patch.inspectionNotes = String(inspectionNotes).trim();
    if (pickupMileage !== undefined && pickupMileage !== null) {
      patch.pickupMileage = Number(pickupMileage);
    }
    if (Array.isArray(invoiceItems)) {
      patch.invoiceItems = invoiceItems.map((item) => ({
        description: String(item.description || 'Service Item').trim(),
        cost: Number(item.cost) || 0,
      }));
      patch.estimatedCost = patch.invoiceItems.reduce((sum, i) => sum + i.cost, 0);
    } else if (estimatedCost !== undefined) {
      patch.estimatedCost = Number(estimatedCost);
    }
    if (invoiceStatus !== undefined) patch.invoiceStatus = String(invoiceStatus).trim();
    if (remarks !== undefined) patch.remarks = String(remarks).trim();

    if (status !== undefined || note) {
      const timeline = Array.isArray(existing.timeline) ? [...existing.timeline] : [];
      timeline.push({
        status: status || existing.status,
        updatedBy: req.user?.name || 'System',
        role: req.user?.role || 'workshop',
        note: String(note || inspectionNotes || `Updated status to ${status || existing.status}`).trim(),
        timestamp: new Date().toISOString(),
      });
      patch.timeline = timeline;
    }

    const updated = await store.update('bookings', req.params.id, patch);
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

router.post('/:id/pay', optionalAuth, async (req, res, next) => {
  try {
    const existing = await store.getById('bookings', req.params.id);
    if (!existing) {
      return res.status(404).json({ error: 'Booking not found' });
    }
    const timeline = Array.isArray(existing.timeline) ? [...existing.timeline] : [];
    timeline.push({
      status: existing.status,
      updatedBy: req.user?.name || existing.ownerName || 'Vehicle Owner',
      role: req.user?.role || 'owner',
      note: `Invoice paid (PKR ${existing.estimatedCost})`,
      timestamp: new Date().toISOString(),
    });

    const updated = await store.update('bookings', req.params.id, {
      invoiceStatus: 'Paid',
      timeline,
    });
    return res.json(updated);
  } catch (err) {
    return next(err);
  }
});

router.delete('/:id', optionalAuth, async (req, res, next) => {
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
