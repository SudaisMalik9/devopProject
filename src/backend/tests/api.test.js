const request = require('supertest');
const { createApp } = require('../src/app');
const { store } = require('../src/repositories/store');

describe('Smart Auto Care Mobile Backend API', () => {
  let app;

  beforeEach(() => {
    store.resetMemory();
    app = createApp();
  });

  describe('Health, Version & Observability endpoints', () => {
    it('GET / returns API metadata with App Version banner', async () => {
      const res = await request(app).get('/');
      expect(res.statusCode).toBe(200);
      expect(res.body.project).toContain('Smart Auto Care');
      expect(res.body.appVersion).toMatch(/^App Version: v/);
    });

    it('GET /health returns ok status and version tracking banner', async () => {
      const res = await request(app).get('/health');
      expect(res.statusCode).toBe(200);
      expect(res.body.status).toBe('ok');
      expect(res.body.appVersion).toMatch(/^App Version: /);
      expect(typeof res.body.uptimeSeconds).toBe('number');
    });

    it('GET /ready returns readiness probe', async () => {
      const res = await request(app).get('/ready');
      expect(res.statusCode).toBe(200);
      expect(res.body.ready).toBe(true);
    });

    it('GET /metrics exposes Prometheus metrics including HTTP counters and histograms', async () => {
      await request(app).get('/health');
      const res = await request(app).get('/metrics');
      expect(res.statusCode).toBe(200);
      expect(res.headers['content-type']).toContain('text/plain');
      expect(res.text).toContain('http_requests_total');
      expect(res.text).toContain('http_request_duration_seconds');
    });
  });

  describe('Vehicles API', () => {
    it('lists seeded vehicles and creates/updates/deletes a vehicle', async () => {
      const listRes = await request(app).get('/api/vehicles');
      expect(listRes.statusCode).toBe(200);
      expect(listRes.body.count).toBeGreaterThanOrEqual(3);

      const createRes = await request(app).post('/api/vehicles').send({
        registrationNumber: 'rwp-999',
        make: 'Suzuki',
        model: 'Alto',
        year: 2024,
        type: 'Car',
        fuelType: 'Petrol',
        transmission: 'Automatic',
        mileage: 4200,
        color: 'Pearl Black',
        ownerName: 'Sudais Malik',
      });
      expect(createRes.statusCode).toBe(201);
      expect(createRes.body.registrationNumber).toBe('RWP-999');
      expect(createRes.body.nextServiceMileage).toBe(9200);

      const id = createRes.body.id;

      const patchRes = await request(app).patch(`/api/vehicles/${id}`).send({ mileage: 6500 });
      expect(patchRes.statusCode).toBe(200);
      expect(patchRes.body.mileage).toBe(6500);

      const deleteRes = await request(app).delete(`/api/vehicles/${id}`);
      expect(deleteRes.statusCode).toBe(204);
    });

    it('rejects invalid vehicle payload with 400', async () => {
      const res = await request(app).post('/api/vehicles').send({ make: 'Honda' });
      expect(res.statusCode).toBe(400);
    });
  });

  describe('Workshops API', () => {
    it('lists workshops and supports service filtering', async () => {
      const res = await request(app).get('/api/workshops?service=Brake');
      expect(res.statusCode).toBe(200);
      expect(res.body.count).toBeGreaterThanOrEqual(1);
    });

    it('creates a new workshop', async () => {
      const res = await request(app).post('/api/workshops').send({
        name: 'Metro Auto Experts',
        location: 'F-10 Markaz, Islamabad',
        city: 'Islamabad',
        services: ['Oil Change', 'AC Service'],
      });
      expect(res.statusCode).toBe(201);
      expect(res.body.name).toBe('Metro Auto Experts');
    });
  });

  describe('Bookings & Job Tracking API', () => {
    it('creates a service booking and transitions status to Completed', async () => {
      const createRes = await request(app).post('/api/bookings').send({
        vehicleLabel: 'Honda Civic - ABC-123',
        ownerName: 'Sudais Malik',
        workshopName: 'AutoCare Premium Workshop',
        workshopLocation: 'Saddar, Rawalpindi',
        serviceType: 'AC Service',
        date: '2026-12-25',
        timeSlot: '11:00 AM',
        remarks: 'Cooling gas refill needed',
      });
      expect(createRes.statusCode).toBe(201);
      expect(createRes.body.status).toBe('Pending');

      const id = createRes.body.id;
      const updateRes = await request(app).patch(`/api/bookings/${id}/status`).send({
        status: 'Completed',
        assignedDriver: 'Bilal Ahmed',
        estimatedCost: 9500,
      });
      expect(updateRes.statusCode).toBe(200);
      expect(updateRes.body.status).toBe('Completed');
      expect(updateRes.body.invoiceStatus).toBe('Issued');
    });

    it('rejects invalid booking status transitions', async () => {
      const res = await request(app).patch('/api/bookings/bk-3001/status').send({
        status: 'InvalidStatus',
      });
      expect(res.statusCode).toBe(400);
    });
  });

  describe('Reminders & Dashboard Summary', () => {
    it('creates and completes a maintenance reminder', async () => {
      const res = await request(app).post('/api/reminders').send({
        vehicleLabel: 'Honda Civic - ABC-123',
        title: 'Tyre Rotation',
        dueMileage: 42000,
        dueDate: '2027-02-01',
        priority: 'Medium',
      });
      expect(res.statusCode).toBe(201);

      const patchRes = await request(app).patch(`/api/reminders/${res.body.id}`).send({ completed: true });
      expect(patchRes.statusCode).toBe(200);
      expect(patchRes.body.completed).toBe(true);
    });

    it('returns live dashboard summary stats and handles simulated 500 error', async () => {
      const summary = await request(app).get('/api/dashboard/summary');
      expect(summary.statusCode).toBe(200);
      expect(summary.body.stats.totalVehicles).toBeGreaterThanOrEqual(3);

      const errRes = await request(app).post('/api/dashboard/simulate-error');
      expect(errRes.statusCode).toBe(500);
    });
  });
});
