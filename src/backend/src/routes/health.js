const express = require('express');
const { getVersionInfo } = require('../config/version');
const { getDatabaseStatus } = require('../config/firebase');

const router = express.Router();

router.get('/health', (req, res) => {
  const versionInfo = getVersionInfo();
  const dbStatus = getDatabaseStatus();

  res.status(200).json({
    status: 'ok',
    service: versionInfo.service,
    appVersion: versionInfo.banner,
    version: versionInfo.version,
    environment: versionInfo.environment,
    commitSha: versionInfo.commitSha,
    database: dbStatus.mode,
    firestoreConnected: dbStatus.connected,
    uptimeSeconds: Math.round(process.uptime()),
    timestamp: new Date().toISOString(),
  });
});

router.get('/ready', (req, res) => {
  const versionInfo = getVersionInfo();
  res.status(200).json({
    ready: true,
    service: versionInfo.service,
    appVersion: versionInfo.banner,
    timestamp: new Date().toISOString(),
  });
});

router.get('/api/version', (req, res) => {
  const versionInfo = getVersionInfo();
  res.status(200).json(versionInfo);
});

module.exports = router;
