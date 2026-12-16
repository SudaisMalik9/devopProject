const client = require('prom-client');

const register = new client.Registry();

register.setDefaultLabels({
  app: 'smart-auto-care-api',
});

client.collectDefaultMetrics({
  register,
  prefix: 'smart_auto_care_',
});

const httpRequestsTotal = new client.Counter({
  name: 'http_requests_total',
  help: 'Total number of HTTP requests handled by Smart Auto Care API',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register],
});

const httpRequestDurationSeconds = new client.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status_code'],
  buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5],
  registers: [register],
});

const httpErrorsTotal = new client.Counter({
  name: 'http_errors_total',
  help: 'Total number of HTTP 5xx server errors',
  labelNames: ['method', 'route', 'status_code'],
  registers: [register],
});

const vehiclesGauge = new client.Gauge({
  name: 'smart_auto_care_vehicles_total',
  help: 'Current number of registered vehicles in Smart Auto Care',
  registers: [register],
});

const workshopsGauge = new client.Gauge({
  name: 'smart_auto_care_workshops_total',
  help: 'Current number of active workshops in Smart Auto Care',
  registers: [register],
});

const bookingsGauge = new client.Gauge({
  name: 'smart_auto_care_bookings_total',
  help: 'Current number of service bookings grouped by status',
  labelNames: ['status'],
  registers: [register],
});

function normalizeRoute(req) {
  if (req.route && req.route.path) {
    return `${req.baseUrl || ''}${req.route.path}`;
  }
  return req.path || 'unknown';
}

function metricsMiddleware(req, res, next) {
  if (req.path === '/metrics') {
    return next();
  }

  const start = process.hrtime.bigint();

  res.on('finish', () => {
    const durationNs = Number(process.hrtime.bigint() - start);
    const durationSeconds = durationNs / 1e9;
    const route = normalizeRoute(req);
    const statusCode = String(res.statusCode);
    const labels = {
      method: req.method,
      route,
      status_code: statusCode,
    };

    httpRequestsTotal.inc(labels);
    httpRequestDurationSeconds.observe(labels, durationSeconds);

    if (res.statusCode >= 500) {
      httpErrorsTotal.inc(labels);
    }
  });

  return next();
}

function updateBusinessMetrics({ vehiclesCount, workshopsCount, bookingsByStatus }) {
  if (typeof vehiclesCount === 'number') {
    vehiclesGauge.set(vehiclesCount);
  }
  if (typeof workshopsCount === 'number') {
    workshopsGauge.set(workshopsCount);
  }
  if (bookingsByStatus && typeof bookingsByStatus === 'object') {
    const knownStatuses = ['Pending', 'Confirmed', 'Picked Up', 'In Progress', 'Completed', 'Cancelled'];
    for (const status of knownStatuses) {
      bookingsGauge.set({ status }, bookingsByStatus[status] || 0);
    }
  }
}

module.exports = {
  register,
  metricsMiddleware,
  updateBusinessMetrics,
  httpRequestsTotal,
  httpRequestDurationSeconds,
  httpErrorsTotal,
};
