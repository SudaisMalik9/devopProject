// Single source of truth for Task 2.5 Live CI/CD Verification.
// Update DEFAULT_APP_VERSION (e.g. to 'v1.0.1 - Live Change Verified')
// and push to main to demonstrate automated zero-downtime deployment.
const DEFAULT_APP_VERSION = 'v1.0.1 - Live Change Verified';

function getVersionInfo() {
  const version = process.env.APP_VERSION || DEFAULT_APP_VERSION;
  return {
    version,
    banner: `App Version: ${version}`,
    service: process.env.SERVICE_NAME || 'smart-auto-care-api',
    environment: process.env.NODE_ENV || 'development',
    commitSha: process.env.GIT_COMMIT_SHA || 'local',
  };
}

module.exports = {
  DEFAULT_APP_VERSION,
  getVersionInfo,
};
