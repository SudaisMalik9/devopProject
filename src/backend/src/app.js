const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const pinoHttp = require('pino-http');
const logger = require('./config/logger');
const { register, metricsMiddleware } = require('./config/metrics');
const { getVersionInfo } = require('./config/version');
const { getDatabaseStatus } = require('./config/firebase');

const healthRoutes = require('./routes/health');
const authRoutes = require('./routes/auth');
const vehicleRoutes = require('./routes/vehicles');
const workshopRoutes = require('./routes/workshops');
const bookingRoutes = require('./routes/bookings');
const reminderRoutes = require('./routes/reminders');
const dashboardRoutes = require('./routes/dashboard');
const chatRoutes = require('./routes/chat');
const staffRoutes = require('./routes/staff');

function createApp() {
  const app = express();

  app.use(helmet());
  app.use(
    cors({
      origin: process.env.CORS_ORIGIN || '*',
    })
  );
  app.use(express.json({ limit: '1mb' }));

  app.use(
    pinoHttp({
      logger,
      autoLogging: {
        ignore: (req) => req.url === '/metrics',
      },
    })
  );

  app.use(metricsMiddleware);

  app.get('/', (req, res) => {
    const versionInfo = getVersionInfo();
    const dbStatus = getDatabaseStatus();
    res.status(200).json({
      project: 'Smart Auto Care — Mobile Backend API',
      tagline: 'Your car, our responsibility',
      appVersion: versionInfo.banner,
      version: versionInfo.version,
      database: dbStatus.mode,
      endpoints: {
        health: '/health',
        readiness: '/ready',
        version: '/api/version',
        metrics: '/metrics',
        auth: '/api/auth',
        vehicles: '/api/vehicles',
        workshops: '/api/workshops',
        bookings: '/api/bookings',
        reminders: '/api/reminders',
        staff: '/api/staff',
        chat: '/api/chat',
        assistant: '/api/chat/assistant',
        dashboardSummary: '/api/dashboard/summary',
      },
    });
  });

  app.get('/metrics', async (req, res) => {
    try {
      res.set('Content-Type', register.contentType);
      res.end(await register.metrics());
    } catch (err) {
      res.status(500).json({ error: err.message });
    }
  });

  app.use('/', healthRoutes);
  app.use('/api/auth', authRoutes);
  app.use('/api/vehicles', vehicleRoutes);
  app.use('/api/workshops', workshopRoutes);
  app.use('/api/bookings', bookingRoutes);
  app.use('/api/reminders', reminderRoutes);
  app.use('/api/dashboard', dashboardRoutes);
  app.use('/api/chat', chatRoutes);
  app.use('/api/staff', staffRoutes);

  app.use((req, res) => {
    res.status(404).json({
      error: 'Endpoint not found',
      path: req.originalUrl,
    });
  });

  app.use((err, req, res, _next) => {
    logger.error({ err, path: req.originalUrl, method: req.method }, 'Unhandled API error');
    res.status(err.statusCode || 500).json({
      error: err.message || 'Internal Server Error',
    });
  });

  return app;
}

module.exports = { createApp };
