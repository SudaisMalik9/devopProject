const admin = require('firebase-admin');
const fs = require('fs');
const logger = require('./logger');

let firestoreDb = null;
let databaseMode = 'memory-demo';

function parseServiceAccount(raw) {
  if (!raw) return null;
  const trimmed = raw.trim();
  if (trimmed.startsWith('{')) {
    return JSON.parse(trimmed);
  }
  // Support base64-encoded service account JSON (ideal for K8s Secrets / GitHub Secrets)
  const decoded = Buffer.from(trimmed, 'base64').toString('utf8');
  return JSON.parse(decoded);
}

function buildSplitServiceAccount() {
  const projectId = process.env.FIREBASE_PROJECT_ID;
  const clientEmail = process.env.FIREBASE_CLIENT_EMAIL;
  const combinedKey =
    process.env.FIREBASE_PRIVATE_KEY ||
    [
      process.env.FIREBASE_PRIVATE_KEY_1,
      process.env.FIREBASE_PRIVATE_KEY_2,
      process.env.FIREBASE_PRIVATE_KEY_3,
      process.env.FIREBASE_PRIVATE_KEY_4,
    ]
      .filter(Boolean)
      .join('');

  if (!projectId || !clientEmail || !combinedKey) {
    return null;
  }

  let privateKey = combinedKey.trim();
  if (!privateKey.includes('BEGIN PRIVATE KEY')) {
    privateKey = Buffer.from(privateKey, 'base64').toString('utf8');
  }
  privateKey = privateKey.replace(/\\n/g, '\n');

  return {
    project_id: projectId.trim(),
    client_email: clientEmail.trim(),
    private_key: privateKey,
  };
}

function initFirebase() {
  if (firestoreDb) {
    return { db: firestoreDb, mode: databaseMode };
  }

  // In automated unit tests without an explicit emulator, keep tests hermetic in memory
  if (process.env.NODE_ENV === 'test' && !process.env.USE_FIREBASE_IN_TESTS) {
    databaseMode = 'memory-demo';
    return { db: null, mode: databaseMode };
  }

  try {
    const projectId = process.env.FIREBASE_PROJECT_ID;
    const rawServiceAccount = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;
    const splitServiceAccount = buildSplitServiceAccount();
    const credPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
    const emulatorHost = process.env.FIRESTORE_EMULATOR_HOST;

    if (admin.apps.length === 0) {
      if (rawServiceAccount) {
        const serviceAccount = parseServiceAccount(rawServiceAccount);
        admin.initializeApp({
          credential: admin.credential.cert(serviceAccount),
          projectId: projectId || serviceAccount.project_id,
        });
        firestoreDb = admin.firestore();
        databaseMode = 'firestore';
        logger.info(
          { projectId: projectId || serviceAccount.project_id },
          'Connected to Firebase Cloud Firestore via FIREBASE_SERVICE_ACCOUNT_JSON'
        );
      } else if (splitServiceAccount) {
        admin.initializeApp({
          credential: admin.credential.cert(splitServiceAccount),
          projectId: splitServiceAccount.project_id,
        });
        firestoreDb = admin.firestore();
        databaseMode = 'firestore';
        logger.info(
          { projectId: splitServiceAccount.project_id },
          'Connected to Firebase Cloud Firestore via split Firebase credentials'
        );
      } else if (credPath && fs.existsSync(credPath)) {
        const serviceAccount = JSON.parse(fs.readFileSync(credPath, 'utf8'));
        admin.initializeApp({
          credential: admin.credential.cert(serviceAccount),
          projectId: projectId || serviceAccount.project_id,
        });
        firestoreDb = admin.firestore();
        databaseMode = 'firestore';
        logger.info(
          { projectId: projectId || serviceAccount.project_id },
          'Connected to Firebase Cloud Firestore via GOOGLE_APPLICATION_CREDENTIALS'
        );
      } else if (emulatorHost) {
        admin.initializeApp({
          projectId: projectId || 'smart-auto-care-local',
        });
        firestoreDb = admin.firestore();
        databaseMode = 'firestore-emulator';
        logger.info(
          { emulatorHost, projectId: projectId || 'smart-auto-care-local' },
          'Connected to Firebase Firestore Emulator'
        );
      } else {
        databaseMode = 'memory-demo';
        logger.warn(
          'Firebase credentials not configured; running in memory-demo fallback mode. Set FIREBASE_SERVICE_ACCOUNT_JSON or FIRESTORE_EMULATOR_HOST to enable Cloud Firestore.'
        );
      }
    } else {
      firestoreDb = admin.firestore();
      databaseMode = emulatorHost ? 'firestore-emulator' : 'firestore';
    }
  } catch (err) {
    logger.error({ err }, 'Failed to initialize Firebase Firestore; falling back to memory-demo mode');
    firestoreDb = null;
    databaseMode = 'memory-demo';
  }

  return { db: firestoreDb, mode: databaseMode };
}

function getDatabaseStatus() {
  return {
    mode: databaseMode,
    connected: firestoreDb !== null,
    projectId: process.env.FIREBASE_PROJECT_ID || null,
  };
}

module.exports = {
  initFirebase,
  getDatabaseStatus,
};
