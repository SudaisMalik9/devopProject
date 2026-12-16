const pino = require('pino');
const { getVersionInfo } = require('./version');

const versionInfo = getVersionInfo();

const logger = pino({
  level: process.env.LOG_LEVEL || (process.env.NODE_ENV === 'test' ? 'silent' : 'info'),
  base: {
    service: versionInfo.service,
    app_version: versionInfo.version,
    env: versionInfo.environment,
  },
  timestamp: pino.stdTimeFunctions.isoTime,
  formatters: {
    level(label) {
      return { level: label };
    },
  },
});

module.exports = logger;
