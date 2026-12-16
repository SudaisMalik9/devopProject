const { v4: uuidv4 } = require('uuid');
const { initFirebase } = require('../config/firebase');
const { updateBusinessMetrics } = require('../config/metrics');
const logger = require('../config/logger');

const SEED_DATA = {
  vehicles: [
    {
      id: 'veh-1001',
      ownerId: 'owner-sudais',
      ownerName: 'Sudais Malik',
      registrationNumber: 'ABC-123',
      make: 'Honda',
      model: 'Civic',
      year: 2022,
      type: 'Car',
      fuelType: 'Petrol',
      transmission: 'Automatic',
      mileage: 38400,
      nextServiceMileage: 40000,
      color: 'Platinum White',
      createdAt: '2026-10-01T09:00:00.000Z',
    },
    {
      id: 'veh-1002',
      ownerId: 'owner-shaheer',
      ownerName: 'Shaheer Faisal',
      registrationNumber: 'XYZ-456',
      make: 'Toyota',
      model: 'Corolla Altis',
      year: 2021,
      type: 'Car',
      fuelType: 'Petrol',
      transmission: 'Automatic',
      mileage: 54200,
      nextServiceMileage: 55000,
      color: 'Silver Metallic',
      createdAt: '2026-10-05T11:30:00.000Z',
    },
    {
      id: 'veh-1003',
      ownerId: 'owner-mustafa',
      ownerName: 'Mustafa Tahir',
      registrationNumber: 'ISB-789',
      make: 'Kia',
      model: 'Sportage',
      year: 2023,
      type: 'SUV',
      fuelType: 'Hybrid',
      transmission: 'Automatic',
      mileage: 19600,
      nextServiceMileage: 25000,
      color: 'Graphite Grey',
      createdAt: '2026-11-12T14:15:00.000Z',
    },
  ],
  workshops: [
    {
      id: 'ws-2001',
      name: 'AutoCare Premium Workshop',
      location: 'Saddar, Rawalpindi',
      city: 'Rawalpindi',
      phone: '+92-51-555-0101',
      rating: 4.8,
      verified: true,
      openHours: '08:30 AM - 08:00 PM',
      services: ['General Service', 'Oil Change', 'Engine Repair', 'Brake Service', 'AC Service'],
    },
    {
      id: 'ws-2002',
      name: 'Elite Motors Service Centre',
      location: 'Commercial Market, Rawalpindi',
      city: 'Rawalpindi',
      phone: '+92-51-555-0102',
      rating: 4.7,
      verified: true,
      openHours: '09:00 AM - 07:30 PM',
      services: ['General Service', 'Electrical Repair', 'AC Service', 'Tyre Service', 'Car Wash'],
    },
    {
      id: 'ws-2003',
      name: 'QuickFix Auto Workshop',
      location: 'Bahria Town, Rawalpindi',
      city: 'Rawalpindi',
      phone: '+92-51-555-0103',
      rating: 4.6,
      verified: true,
      openHours: '08:00 AM - 09:00 PM',
      services: ['Oil Change', 'Brake Service', 'Tyre Service', 'Car Wash', 'General Service'],
    },
    {
      id: 'ws-2004',
      name: 'City Motors Garage',
      location: 'Chaklala, Rawalpindi',
      city: 'Rawalpindi',
      phone: '+92-51-555-0104',
      rating: 4.5,
      verified: true,
      openHours: '09:00 AM - 07:00 PM',
      services: ['Engine Repair', 'Electrical Repair', 'Brake Service', 'General Service'],
    },
  ],
  bookings: [
    {
      id: 'bk-3001',
      vehicleId: 'veh-1001',
      vehicleLabel: 'Honda Civic - ABC-123',
      ownerName: 'Sudais Malik',
      workshopId: 'ws-2001',
      workshopName: 'AutoCare Premium Workshop',
      workshopLocation: 'Saddar, Rawalpindi',
      serviceType: 'Oil Change',
      date: '2026-12-18',
      timeSlot: '10:00 AM',
      remarks: 'Use 5W-30 synthetic oil and check air filter',
      status: 'In Progress',
      assignedDriver: 'Bilal Ahmed',
      pickupLocation: 'Satellite Town, Rawalpindi',
      estimatedCost: 8500,
      invoiceStatus: 'Pending',
      createdAt: '2026-12-14T08:00:00.000Z',
      updatedAt: '2026-12-16T09:15:00.000Z',
    },
    {
      id: 'bk-3002',
      vehicleId: 'veh-1002',
      vehicleLabel: 'Toyota Corolla Altis - XYZ-456',
      ownerName: 'Shaheer Faisal',
      workshopId: 'ws-2002',
      workshopName: 'Elite Motors Service Centre',
      workshopLocation: 'Commercial Market, Rawalpindi',
      serviceType: 'Brake Service',
      date: '2026-12-19',
      timeSlot: '02:00 PM',
      remarks: 'Squeaking sound from front brake pads',
      status: 'Confirmed',
      assignedDriver: 'Hamza Khan',
      pickupLocation: 'Chaklala Scheme 3, Rawalpindi',
      estimatedCost: 12000,
      invoiceStatus: 'Pending',
      createdAt: '2026-12-15T10:20:00.000Z',
      updatedAt: '2026-12-15T14:00:00.000Z',
    },
    {
      id: 'bk-3003',
      vehicleId: 'veh-1003',
      vehicleLabel: 'Kia Sportage - ISB-789',
      ownerName: 'Mustafa Tahir',
      workshopId: 'ws-2003',
      workshopName: 'QuickFix Auto Workshop',
      workshopLocation: 'Bahria Town, Rawalpindi',
      serviceType: 'General Service',
      date: '2026-12-10',
      timeSlot: '11:00 AM',
      remarks: '20,000 km scheduled inspection',
      status: 'Completed',
      assignedDriver: 'Bilal Ahmed',
      pickupLocation: 'Bahria Town Phase 7, Rawalpindi',
      estimatedCost: 15500,
      invoiceStatus: 'Paid',
      createdAt: '2026-12-08T09:00:00.000Z',
      updatedAt: '2026-12-10T16:30:00.000Z',
    },
  ],
  reminders: [
    {
      id: 'rem-4001',
      vehicleId: 'veh-1001',
      vehicleLabel: 'Honda Civic - ABC-123',
      title: '40,000 km Major Service',
      dueMileage: 40000,
      dueDate: '2027-01-10',
      priority: 'High',
      completed: false,
      createdAt: '2026-12-01T09:00:00.000Z',
    },
    {
      id: 'rem-4002',
      vehicleId: 'veh-1002',
      vehicleLabel: 'Toyota Corolla Altis - XYZ-456',
      title: 'Brake Fluid & Pad Inspection',
      dueMileage: 55000,
      dueDate: '2026-12-22',
      priority: 'High',
      completed: false,
      createdAt: '2026-12-05T12:00:00.000Z',
    },
  ],
};

class SmartAutoCareStore {
  constructor() {
    this.memory = {
      vehicles: structuredClone(SEED_DATA.vehicles),
      workshops: structuredClone(SEED_DATA.workshops),
      bookings: structuredClone(SEED_DATA.bookings),
      reminders: structuredClone(SEED_DATA.reminders),
    };
    this.seededFirestore = false;
  }

  _getDb() {
    const { db } = initFirebase();
    return db;
  }

  resetMemory() {
    this.memory = {
      vehicles: structuredClone(SEED_DATA.vehicles),
      workshops: structuredClone(SEED_DATA.workshops),
      bookings: structuredClone(SEED_DATA.bookings),
      reminders: structuredClone(SEED_DATA.reminders),
    };
  }

  async ensureSeeded() {
    const db = this._getDb();
    if (!db || this.seededFirestore) {
      await this.refreshMetrics();
      return;
    }

    try {
      const collections = ['vehicles', 'workshops', 'bookings', 'reminders'];
      for (const col of collections) {
        const snap = await db.collection(col).limit(1).get();
        if (snap.empty) {
          const batch = db.batch();
          for (const item of SEED_DATA[col]) {
            batch.set(db.collection(col).doc(item.id), item);
          }
          await batch.commit();
          logger.info({ collection: col, count: SEED_DATA[col].length }, 'Seeded Cloud Firestore collection');
        }
      }
      this.seededFirestore = true;
    } catch (err) {
      logger.error({ err }, 'Error checking/seeding Firestore collections');
    }

    await this.refreshMetrics();
  }

  async list(collectionName) {
    const db = this._getDb();
    if (!db) {
      return [...this.memory[collectionName]];
    }
    const snap = await db.collection(collectionName).get();
    return snap.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }

  async getById(collectionName, id) {
    const db = this._getDb();
    if (!db) {
      return this.memory[collectionName].find((item) => item.id === id) || null;
    }
    const doc = await db.collection(collectionName).doc(id).get();
    if (!doc.exists) return null;
    return { id: doc.id, ...doc.data() };
  }

  async create(collectionName, data, idPrefix = 'doc') {
    const id = data.id || `${idPrefix}-${uuidv4().slice(0, 8)}`;
    const now = new Date().toISOString();
    const record = {
      ...data,
      id,
      createdAt: data.createdAt || now,
      updatedAt: now,
    };

    const db = this._getDb();
    if (!db) {
      this.memory[collectionName].unshift(record);
    } else {
      await db.collection(collectionName).doc(id).set(record);
    }

    await this.refreshMetrics();
    return record;
  }

  async update(collectionName, id, patch) {
    const existing = await this.getById(collectionName, id);
    if (!existing) return null;

    const updated = {
      ...existing,
      ...patch,
      id,
      updatedAt: new Date().toISOString(),
    };

    const db = this._getDb();
    if (!db) {
      const idx = this.memory[collectionName].findIndex((item) => item.id === id);
      if (idx === -1) return null;
      this.memory[collectionName][idx] = updated;
    } else {
      await db.collection(collectionName).doc(id).set(updated, { merge: true });
    }

    await this.refreshMetrics();
    return updated;
  }

  async remove(collectionName, id) {
    const existing = await this.getById(collectionName, id);
    if (!existing) return false;

    const db = this._getDb();
    if (!db) {
      this.memory[collectionName] = this.memory[collectionName].filter((item) => item.id !== id);
    } else {
      await db.collection(collectionName).doc(id).delete();
    }

    await this.refreshMetrics();
    return true;
  }

  async refreshMetrics() {
    try {
      const [vehicles, workshops, bookings] = await Promise.all([
        this.list('vehicles'),
        this.list('workshops'),
        this.list('bookings'),
      ]);
      const bookingsByStatus = {};
      for (const b of bookings) {
        const s = b.status || 'Pending';
        bookingsByStatus[s] = (bookingsByStatus[s] || 0) + 1;
      }
      updateBusinessMetrics({
        vehiclesCount: vehicles.length,
        workshopsCount: workshops.length,
        bookingsByStatus,
      });
    } catch (err) {
      logger.warn({ err }, 'Skipped business metric refresh');
    }
  }
}

const store = new SmartAutoCareStore();

module.exports = {
  store,
  SEED_DATA,
};
