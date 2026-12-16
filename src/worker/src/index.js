require('dotenv').config();

const express = require('express');
const pino = require('pino');
const client = require('prom-client');

const APP_VERSION = process.env.APP_VERSION || 'v1.0.0';
const PORT = Number(process.env.WORKER_PORT) || 5001;
const BACKEND_URL = process.env.BACKEND_URL || 'http://smart-auto-care-backend:5000';
const POLL_INTERVAL_MS = Number(process.env.POLL_INTERVAL_MS) || 60000;

const logger = pino({
  level: process.env.LOG_LEVEL || (process.env.NODE_ENV === 'test' ? 'silent' : 'info'),
  base: {
    service: 'smart-auto-care-worker',
    app_version: APP_VERSION,
  },
  timestamp: pino.stdTimeFunctions.isoTime,
});

const register = new client.Registry();
register.setDefaultLabels({ app: 'smart-auto-care-worker' });
client.collectDefaultMetrics({ register, prefix: 'smart_auto_care_worker_' });

const maintenanceAlertsGauge = new client.Gauge({
  name: 'smart_auto_care_due_maintenance_vehicles',
  help: 'Number of vehicles within 2000 km of their next scheduled maintenance',
  registers: [register],
});

const workerRunsCounter = new client.Counter({
  name: 'smart_auto_care_worker_scans_total',
  help: 'Total number of maintenance reminder scan cycles executed',
  labelNames: ['outcome'],
  registers: [register],
});

let lastScan = {
  timestamp: null,
  dueVehicles: [],
  status: 'idle',
};

function evaluateVehiclesForMaintenance(vehicles) {
  return (vehicles || []).filter((v) => {
    const mileage = Number(v.mileage) || 0;
    const nextService = Number(v.nextServiceMileage) || mileage + 5000;
    return nextService - mileage <= 2000;
  });
}

async function runMaintenanceScan(fetchImpl = fetch) {
  try {
    const res = await fetchImpl(`${BACKEND_URL}/api/vehicles`);
    if (!res.ok) {
      throw new Error(`Backend responded with status ${res.status}`);
    }
    const payload = await res.json();
    const due = evaluateVehiclesForMaintenance(payload.vehicles);

    maintenanceAlertsGauge.set(due.length);
    workerRunsCounter.inc({ outcome: 'success' });

    lastScan = {
      timestamp: new Date().toISOString(),
      dueVehicles: due.map((v) => ({
        id: v.id,
        registrationNumber: v.registrationNumber,
        vehicle: `${v.make} ${v.model}`,
        mileage: v.mileage,
        nextServiceMileage: v.nextServiceMileage,
        remainingKm: (v.nextServiceMileage || 0) - (v.mileage || 0),
      })),
      status: 'ok',
    };

    logger.info(
      { dueCount: due.length, totalVehicles: (payload.vehicles || []).length },
      'Completed scheduled maintenance threshold scan'
    );
    return lastScan;
  } catch (err) {
    workerRunsCounter.inc({ outcome: 'error' });
    lastScan = {
      timestamp: new Date().toISOString(),
      dueVehicles: [],
      status: `degraded: ${err.message}`,
    };
    logger.warn({ err, backendUrl: BACKEND_URL }, 'Maintenance scan could not reach backend API');
    return lastScan;
  }
}

function createWorkerApp() {
  const app = express();

  app.get('/health', (req, res) => {
    res.json({
      status: 'ok',
      service: 'smart-auto-care-worker',
      appVersion: `App Version: ${APP_VERSION}`,
      backendUrl: BACKEND_URL,
      lastScan,
      timestamp: new Date().toISOString(),
    });
  });

  app.get('/alerts', (req, res) => {
    res.json(lastScan);
  });

  app.get('/metrics', async (req, res) => {
    res.set('Content-Type', register.contentType);
    res.end(await register.metrics());
  });

  return app;
}

if (require.main === module) {
  const app = createWorkerApp();
  const server = app.listen(PORT, '0.0.0.0', () => {
    logger.info({ port: PORT, backendUrl: BACKEND_URL }, 'Smart Auto Care Reminder Worker running');
    runMaintenanceScan();
  });

  const interval = setInterval(() => runMaintenanceScan(), POLL_INTERVAL_MS);

  const shutdown = (signal) => {
    logger.info({ signal }, 'Worker shutting down gracefully');
    clearInterval(interval);
    server.close(() => process.exit(0));
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

module.exports = {
  createWorkerApp,
  evaluateVehiclesForMaintenance,
  runMaintenanceScan,
};
