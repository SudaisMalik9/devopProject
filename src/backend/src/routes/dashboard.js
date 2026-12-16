const express = require('express');
const { store } = require('../repositories/store');
const { getVersionInfo } = require('../config/version');
const { getDatabaseStatus } = require('../config/firebase');
const logger = require('../config/logger');

const router = express.Router();

router.get('/summary', async (req, res, next) => {
  try {
    const [vehicles, workshops, bookings, reminders] = await Promise.all([
      store.list('vehicles'),
      store.list('workshops'),
      store.list('bookings'),
      store.list('reminders'),
    ]);

    const statusCounts = bookings.reduce((acc, b) => {
      const s = b.status || 'Pending';
      acc[s] = (acc[s] || 0) + 1;
      return acc;
    }, {});

    const totalRevenuePkr = bookings
      .filter((b) => b.status === 'Completed' || b.invoiceStatus === 'Paid')
      .reduce((sum, b) => sum + (Number(b.estimatedCost) || 0), 0);

    const openReminders = reminders.filter((r) => !r.completed).length;

    res.json({
      appVersion: getVersionInfo().banner,
      version: getVersionInfo().version,
      database: getDatabaseStatus().mode,
      stats: {
        totalVehicles: vehicles.length,
        totalWorkshops: workshops.length,
        verifiedWorkshops: workshops.filter((w) => w.verified).length,
        totalBookings: bookings.length,
        activeJobs: bookings.filter((b) => ['Pending', 'Confirmed', 'Picked Up', 'In Progress'].includes(b.status)).length,
        completedJobs: statusCounts.Completed || 0,
        openReminders,
        totalRevenuePkr,
      },
      bookingsByStatus: statusCounts,
      timestamp: new Date().toISOString(),
    });
  } catch (err) {
    next(err);
  }
});

// Controlled 5xx diagnostic endpoint to test Prometheus/Grafana 5xx Alert Rules & Loki error logs during evaluation
router.post('/simulate-error', (req, res) => {
  const err = new Error('Simulated 500 server error for observability alert verification');
  logger.error({ err, route: '/api/dashboard/simulate-error' }, 'Observability test: simulated HTTP 500 error triggered');
  res.status(500).json({
    error: 'Simulated internal server error (observability alert check)',
    appVersion: getVersionInfo().banner,
    timestamp: new Date().toISOString(),
  });
});

module.exports = router;
