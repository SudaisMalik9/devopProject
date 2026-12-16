const request = require('supertest');
const { createApp } = require('../src/app');
const { store } = require('../src/repositories/store');

describe('Smart Auto Care Mobile Backend API (RBAC, Bookings, Chat & Assistant)', () => {
  let app;

  beforeEach(() => {
    store.resetMemory();
    app = createApp();
  });

  async function loginAs(email) {
    const res = await request(app)
      .post('/api/auth/login')
      .send({ email, password: 'password123' });
    expect(res.statusCode).toBe(200);
    return res.body.token;
  }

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

    it('GET /metrics exposes Prometheus metrics', async () => {
      await request(app).get('/health');
      const res = await request(app).get('/metrics');
      expect(res.statusCode).toBe(200);
      expect(res.text).toContain('http_requests_total');
      expect(res.text).toContain('http_request_duration_seconds');
    });
  });

  describe('Authentication & Role-Based Access Control (RBAC)', () => {
    it('registers a new owner, logs in, and blocks self-registration as admin', async () => {
      const adminAttempt = await request(app).post('/api/auth/register').send({
        name: 'Rogue User',
        email: 'rogue@example.com',
        password: 'password123',
        role: 'admin',
      });
      expect(adminAttempt.statusCode).toBe(403);

      const reg = await request(app).post('/api/auth/register').send({
        name: 'Ali Raza',
        email: 'ali@example.com',
        password: 'password123',
        role: 'owner',
      });
      expect(reg.statusCode).toBe(201);
      expect(reg.body.token).toBeTruthy();
      expect(reg.body.user.role).toBe('owner');

      const me = await request(app)
        .get('/api/auth/me')
        .set('Authorization', `Bearer ${reg.body.token}`);
      expect(me.statusCode).toBe(200);
      expect(me.body.user.email).toBe('ali@example.com');
    });

    it('enforces admin-only access on /api/auth/users and workshop/admin on /api/staff', async () => {
      const ownerToken = await loginAs('owner@smartautocare.pk');
      const adminToken = await loginAs('admin@smartautocare.pk');
      const workshopToken = await loginAs('workshop@smartautocare.pk');

      const ownerUsersRes = await request(app)
        .get('/api/auth/users')
        .set('Authorization', `Bearer ${ownerToken}`);
      expect(ownerUsersRes.statusCode).toBe(403);

      const adminUsersRes = await request(app)
        .get('/api/auth/users')
        .set('Authorization', `Bearer ${adminToken}`);
      expect(adminUsersRes.statusCode).toBe(200);
      expect(adminUsersRes.body.count).toBeGreaterThanOrEqual(4);

      const ownerAddStaff = await request(app)
        .post('/api/staff')
        .set('Authorization', `Bearer ${ownerToken}`)
        .send({ name: 'Unauthorized Tech' });
      expect(ownerAddStaff.statusCode).toBe(403);

      const workshopAddStaff = await request(app)
        .post('/api/staff')
        .set('Authorization', `Bearer ${workshopToken}`)
        .send({ name: 'Zeeshan Mechanic', role: 'Mechanic', specialty: 'AC & Electrical' });
      expect(workshopAddStaff.statusCode).toBe(201);
    });
  });

  describe('Vehicles, Workshops & Bookings Lifecycle + RBAC', () => {
    it('supports vehicle CRUD and workshop filtering', async () => {
      const createRes = await request(app).post('/api/vehicles').send({
        registrationNumber: 'rwp-999',
        make: 'Suzuki',
        model: 'Alto',
        year: 2024,
        mileage: 4200,
      });
      expect(createRes.statusCode).toBe(201);
      expect(createRes.body.registrationNumber).toBe('RWP-999');

      const patchRes = await request(app)
        .patch(`/api/vehicles/${createRes.body.id}`)
        .send({ mileage: 6500 });
      expect(patchRes.statusCode).toBe(200);

      const delRes = await request(app).delete(`/api/vehicles/${createRes.body.id}`);
      expect(delRes.statusCode).toBe(204);

      const wsRes = await request(app).get('/api/workshops?service=Brake');
      expect(wsRes.statusCode).toBe(200);
      expect(wsRes.body.count).toBeGreaterThanOrEqual(1);
    });

    it('enforces booking status RBAC, records timeline, and processes invoice payment', async () => {
      const ownerToken = await loginAs('owner@smartautocare.pk');
      const workshopToken = await loginAs('workshop@smartautocare.pk');

      const createRes = await request(app)
        .post('/api/bookings')
        .set('Authorization', `Bearer ${ownerToken}`)
        .send({
          vehicleLabel: 'Honda Civic - ABC-123',
          workshopId: 'ws-2001',
          workshopName: 'AutoCare Premium Workshop',
          serviceType: 'AC Service',
          date: '2026-12-25',
          timeSlot: '11:00 AM',
          remarks: 'Cooling gas refill',
        });
      expect(createRes.statusCode).toBe(201);
      const id = createRes.body.id;

      // Owner cannot self-complete a booking
      const forbiddenRes = await request(app)
        .patch(`/api/bookings/${id}/status`)
        .set('Authorization', `Bearer ${ownerToken}`)
        .send({ status: 'Completed' });
      expect(forbiddenRes.statusCode).toBe(403);

      // Workshop advances status and attaches itemized invoice
      const completeRes = await request(app)
        .patch(`/api/bookings/${id}/status`)
        .set('Authorization', `Bearer ${workshopToken}`)
        .send({
          status: 'Completed',
          assignedDriver: 'Bilal Ahmed',
          inspectionNotes: 'Condenser cleaned & gas topped up',
          invoiceItems: [
            { description: 'R-134a Refrigerant Refill', cost: 4500 },
            { description: 'Cabin Filter & Labor', cost: 2500 },
          ],
        });
      expect(completeRes.statusCode).toBe(200);
      expect(completeRes.body.estimatedCost).toBe(7000);
      expect(completeRes.body.invoiceStatus).toBe('Issued');
      expect(completeRes.body.timeline.length).toBeGreaterThanOrEqual(2);

      // Owner pays issued invoice
      const payRes = await request(app)
        .post(`/api/bookings/${id}/pay`)
        .set('Authorization', `Bearer ${ownerToken}`);
      expect(payRes.statusCode).toBe(200);
      expect(payRes.body.invoiceStatus).toBe('Paid');
    });
  });

  describe('Real-Time Chat Threads & Smart Auto Care Diagnostic Assistant', () => {
    it('creates chat thread, sends messages between owner and workshop, and diagnoses via assistant', async () => {
      const ownerToken = await loginAs('owner@smartautocare.pk');
      const workshopToken = await loginAs('workshop@smartautocare.pk');

      const threadRes = await request(app)
        .post('/api/chat/threads')
        .set('Authorization', `Bearer ${ownerToken}`)
        .send({
          workshopId: 'ws-2001',
          workshopName: 'AutoCare Premium Workshop',
          subject: 'AC Cooling Query',
        });
      expect([200, 201]).toContain(threadRes.statusCode);
      const threadId = threadRes.body.id;

      const sendMsg = await request(app)
        .post(`/api/chat/threads/${threadId}/messages`)
        .set('Authorization', `Bearer ${ownerToken}`)
        .send({ text: 'How long will the AC gas refill take?' });
      expect(sendMsg.statusCode).toBe(201);

      const workshopReply = await request(app)
        .post(`/api/chat/threads/${threadId}/messages`)
        .set('Authorization', `Bearer ${workshopToken}`)
        .send({ text: 'Around 45 minutes — we can fit you in at 11 AM!' });
      expect(workshopReply.statusCode).toBe(201);

      const msgs = await request(app)
        .get(`/api/chat/threads/${threadId}/messages`)
        .set('Authorization', `Bearer ${ownerToken}`);
      expect(msgs.statusCode).toBe(200);
      expect(msgs.body.count).toBeGreaterThanOrEqual(2);

      const assistant = await request(app)
        .post('/api/chat/assistant')
        .send({ message: 'My front brakes are squeaking when I stop' });
      expect(assistant.statusCode).toBe(200);
      expect(assistant.body.recommendedService).toBe('Brake Service');
      expect(assistant.body.urgency).toBe('High');
    });
  });

  describe('Reminders & Dashboard Summary', () => {
    it('manages reminders, returns summary stats, and handles simulated 500 error', async () => {
      const remRes = await request(app).post('/api/reminders').send({
        vehicleLabel: 'Honda Civic - ABC-123',
        title: 'Tyre Rotation',
        dueMileage: 42000,
        dueDate: '2027-02-01',
      });
      expect(remRes.statusCode).toBe(201);

      const summary = await request(app).get('/api/dashboard/summary');
      expect(summary.statusCode).toBe(200);
      expect(summary.body.stats.totalVehicles).toBeGreaterThanOrEqual(3);

      const errRes = await request(app).post('/api/dashboard/simulate-error');
      expect(errRes.statusCode).toBe(500);
    });
  });
});
