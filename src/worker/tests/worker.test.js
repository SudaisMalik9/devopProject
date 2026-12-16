const request = require('supertest');
const { createWorkerApp, evaluateVehiclesForMaintenance, runMaintenanceScan } = require('../src/index');

describe('Smart Auto Care Maintenance Worker', () => {
  it('flags vehicles within 2000 km of next service', () => {
    const due = evaluateVehiclesForMaintenance([
      { id: '1', make: 'Honda', model: 'Civic', mileage: 39000, nextServiceMileage: 40000 },
      { id: '2', make: 'Kia', model: 'Sportage', mileage: 15000, nextServiceMileage: 25000 },
    ]);
    expect(due).toHaveLength(1);
    expect(due[0].id).toBe('1');
  });

  it('exposes /health and /metrics endpoints', async () => {
    const app = createWorkerApp();
    const health = await request(app).get('/health');
    expect(health.statusCode).toBe(200);
    expect(health.body.status).toBe('ok');
    expect(health.body.appVersion).toMatch(/^App Version: /);

    const metrics = await request(app).get('/metrics');
    expect(metrics.statusCode).toBe(200);
    expect(metrics.text).toContain('smart_auto_care_due_maintenance_vehicles');
  });

  it('runs scan against mocked backend fetch', async () => {
    const mockFetch = async () => ({
      ok: true,
      json: async () => ({
        vehicles: [{ id: 'v1', registrationNumber: 'ABC-123', make: 'Honda', model: 'Civic', mileage: 38500, nextServiceMileage: 40000 }],
      }),
    });

    const scan = await runMaintenanceScan(mockFetch);
    expect(scan.status).toBe('ok');
    expect(scan.dueVehicles).toHaveLength(1);
  });
});
