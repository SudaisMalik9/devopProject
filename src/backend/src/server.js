require('dotenv').config();

const { createApp } = require('./app');
const { initFirebase } = require('./config/firebase');
const { store } = require('./repositories/store');
const { getVersionInfo } = require('./config/version');
const logger = require('./config/logger');

const PORT = Number(process.env.PORT) || 5000;
const HOST = process.env.HOST || '0.0.0.0';

async function start() {
  initFirebase();
  await store.ensureSeeded();

  const app = createApp();
  const server = app.listen(PORT, HOST, () => {
    const versionInfo = getVersionInfo();
    logger.info(
      { port: PORT, host: HOST, appVersion: versionInfo.banner },
      'Smart Auto Care Mobile Backend API listening'
    );
  });

  const shutdown = (signal) => {
    logger.info({ signal }, 'Received shutdown signal, closing HTTP server gracefully');
    server.close(() => {
      logger.info('HTTP server closed cleanly');
      process.exit(0);
    });
    setTimeout(() => process.exit(1), 10000).unref();
  };

  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

start().catch((err) => {
  logger.fatal({ err }, 'Fatal startup failure');
  process.exit(1);
});
