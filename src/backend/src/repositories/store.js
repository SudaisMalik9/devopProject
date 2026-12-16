const { v4: uuidv4 } = require('uuid');
const { initFirebase } = require('../config/firebase');
const { updateBusinessMetrics } = require('../config/metrics');
const { hashPassword } = require('../middleware/auth');
const logger = require('../config/logger');

const DEMO_PASSWORD_HASH = hashPassword('password123');

const SEED_DATA = {
  users: [
    {
      id: 'user-owner-1',
      name: 'Sudais Malik',
      email: 'owner@smartautocare.pk',
      phone: '+92-300-5550101',
      role: 'owner',
      workshopId: null,
      active: true,
      passwordHash: DEMO_PASSWORD_HASH,
      createdAt: '2026-10-01T08:00:00.000Z',
    },
    {
      id: 'user-workshop-1',
      name: 'Mustafa Tahir (AutoCare Workshop)',
      email: 'workshop@smartautocare.pk',
      phone: '+92-300-5550102',
      role: 'workshop',
      workshopId: 'ws-2001',
      active: true,
      passwordHash: DEMO_PASSWORD_HASH,
      createdAt: '2026-10-01T08:10:00.000Z',
    },
    {
      id: 'user-driver-1',
      name: 'Bilal Ahmed',
      email: 'driver@smartautocare.pk',
      phone: '+92-300-5550103',
      role: 'driver',
      workshopId: 'ws-2001',
      active: true,
      passwordHash: DEMO_PASSWORD_HASH,
      createdAt: '2026-10-01T08:20:00.000Z',
    },
    {
      id: 'user-admin-1',
      name: 'Salman Yousafzai (Admin)',
      email: 'admin@smartautocare.pk',
      phone: '+92-300-5550104',
      role: 'admin',
      workshopId: null,
      active: true,
      passwordHash: DEMO_PASSWORD_HASH,
      createdAt: '2026-10-01T08:30:00.000Z',
    },
  ],
  vehicles: [
    {
      id: 'veh-1001',
      ownerId: 'user-owner-1',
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
      ownerId: 'user-owner-1',
      ownerName: 'Usman Tariq',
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
      ownerId: 'user-owner-1',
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
      verified: false,
      openHours: '09:00 AM - 07:00 PM',
      services: ['Engine Repair', 'Electrical Repair', 'Brake Service', 'General Service'],
    },
  ],
  staff: [
    {
      id: 'stf-101',
      workshopId: 'ws-2001',
      name: 'Bilal Ahmed',
      role: 'Driver',
      phone: '+92-300-5550103',
      specialty: 'Vehicle Pickup & Delivery',
      status: 'On Job',
    },
    {
      id: 'stf-102',
      workshopId: 'ws-2001',
      name: 'Kamran Raza',
      role: 'Senior Mechanic',
      phone: '+92-300-5550191',
      specialty: 'Engine & Transmission Diagnostics',
      status: 'Available',
    },
    {
      id: 'stf-103',
      workshopId: 'ws-2001',
      name: 'Hamza Khan',
      role: 'Driver',
      phone: '+92-300-5550192',
      specialty: 'Express Pickup & Drop-off',
      status: 'Available',
    },
  ],
  bookings: [
    {
      id: 'bk-3001',
      ownerId: 'user-owner-1',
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
      assignedMechanic: 'Kamran Raza',
      pickupLocation: 'Satellite Town, Rawalpindi',
      pickupMileage: 38410,
      inspectionNotes: 'Air filter dusty; synthetic 5W-30 oil & genuine filter scheduled.',
      estimatedCost: 8500,
      invoiceItems: [
        { description: '5W-30 Fully Synthetic Oil (4L)', cost: 6200 },
        { description: 'OEM Oil Filter & Air Filter Clean', cost: 1300 },
        { description: 'Workshop Labor & Diagnostics', cost: 1000 },
      ],
      invoiceStatus: 'Pending',
      timeline: [
        {
          status: 'Pending',
          updatedBy: 'Sudais Malik',
          role: 'owner',
          note: 'Booking submitted via Smart Auto Care mobile app',
          timestamp: '2026-12-14T08:00:00.000Z',
        },
        {
          status: 'Confirmed',
          updatedBy: 'AutoCare Premium Workshop',
          role: 'workshop',
          note: 'Slot confirmed; assigned driver Bilal Ahmed',
          timestamp: '2026-12-15T09:00:00.000Z',
        },
        {
          status: 'Picked Up',
          updatedBy: 'Bilal Ahmed',
          role: 'driver',
          note: 'Vehicle picked up from Satellite Town (38,410 km)',
          timestamp: '2026-12-16T08:30:00.000Z',
        },
        {
          status: 'In Progress',
          updatedBy: 'Kamran Raza',
          role: 'workshop',
          note: 'Oil drain & filter replacement underway',
          timestamp: '2026-12-16T09:15:00.000Z',
        },
      ],
      createdAt: '2026-12-14T08:00:00.000Z',
      updatedAt: '2026-12-16T09:15:00.000Z',
    },
    {
      id: 'bk-3002',
      ownerId: 'user-owner-1',
      vehicleId: 'veh-1002',
      vehicleLabel: 'Toyota Corolla Altis - XYZ-456',
      ownerName: 'Usman Tariq',
      workshopId: 'ws-2001',
      workshopName: 'AutoCare Premium Workshop',
      workshopLocation: 'Saddar, Rawalpindi',
      serviceType: 'Brake Service',
      date: '2026-12-19',
      timeSlot: '02:00 PM',
      remarks: 'Squeaking sound from front brake pads',
      status: 'Confirmed',
      assignedDriver: 'Bilal Ahmed',
      assignedMechanic: 'Kamran Raza',
      pickupLocation: 'Chaklala Scheme 3, Rawalpindi',
      pickupMileage: 54200,
      inspectionNotes: '',
      estimatedCost: 12000,
      invoiceItems: [
        { description: 'Front Ceramic Brake Pads Set', cost: 9500 },
        { description: 'Rotor Cleaning & Brake Fluid Top-up', cost: 2500 },
      ],
      invoiceStatus: 'Pending',
      timeline: [
        {
          status: 'Pending',
          updatedBy: 'Usman Tariq',
          role: 'owner',
          note: 'Requested brake pad inspection',
          timestamp: '2026-12-15T10:20:00.000Z',
        },
        {
          status: 'Confirmed',
          updatedBy: 'AutoCare Premium Workshop',
          role: 'workshop',
          note: 'Confirmed for 02:00 PM with driver pickup',
          timestamp: '2026-12-15T14:00:00.000Z',
        },
      ],
      createdAt: '2026-12-15T10:20:00.000Z',
      updatedAt: '2026-12-15T14:00:00.000Z',
    },
    {
      id: 'bk-3003',
      ownerId: 'user-owner-1',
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
      assignedMechanic: 'Kamran Raza',
      pickupLocation: 'Bahria Town Phase 7, Rawalpindi',
      pickupMileage: 19600,
      inspectionNotes: 'All 42 inspection checkpoints passed. Battery 96% health.',
      estimatedCost: 15500,
      invoiceItems: [
        { description: '20,000 km Comprehensive Service Package', cost: 12500 },
        { description: 'Wheel Alignment & Balancing', cost: 3000 },
      ],
      invoiceStatus: 'Paid',
      timeline: [
        {
          status: 'Pending',
          updatedBy: 'Mustafa Tahir',
          role: 'owner',
          note: 'Scheduled 20,000 km service',
          timestamp: '2026-12-08T09:00:00.000Z',
        },
        {
          status: 'Completed',
          updatedBy: 'QuickFix Auto Workshop',
          role: 'workshop',
          note: 'Completed and returned to owner',
          timestamp: '2026-12-10T16:30:00.000Z',
        },
      ],
      createdAt: '2026-12-08T09:00:00.000Z',
      updatedAt: '2026-12-10T16:30:00.000Z',
    },
  ],
  reminders: [
    {
      id: 'rem-4001',
      ownerId: 'user-owner-1',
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
      ownerId: 'user-owner-1',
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
  chat_threads: [
    {
      id: 'thr-5001',
      bookingId: 'bk-3001',
      ownerId: 'user-owner-1',
      ownerName: 'Sudais Malik',
      workshopId: 'ws-2001',
      workshopName: 'AutoCare Premium Workshop',
      subject: 'Honda Civic ABC-123 — Oil Change',
      lastMessage: 'We have completed the oil drain and are checking the cabin filter now.',
      updatedAt: '2026-12-16T09:20:00.000Z',
      createdAt: '2026-12-15T09:05:00.000Z',
    },
  ],
  chat_messages: [
    {
      id: 'msg-6001',
      threadId: 'thr-5001',
      senderId: 'user-owner-1',
      senderName: 'Sudais Malik',
      senderRole: 'owner',
      text: 'Assalam-o-Alaikum, please make sure you use genuine 5W-30 synthetic oil for my Civic.',
      createdAt: '2026-12-15T09:05:00.000Z',
    },
    {
      id: 'msg-6002',
      threadId: 'thr-5001',
      senderId: 'user-workshop-1',
      senderName: 'AutoCare Premium Workshop',
      senderRole: 'workshop',
      text: 'Wa Alaikum Assalam! Confirmed — genuine 5W-30 synthetic oil is in stock and driver Bilal will pick up at 9:30 AM.',
      createdAt: '2026-12-15T09:12:00.000Z',
    },
    {
      id: 'msg-6003',
      threadId: 'thr-5001',
      senderId: 'user-workshop-1',
      senderName: 'AutoCare Premium Workshop',
      senderRole: 'workshop',
      text: 'We have completed the oil drain and are checking the cabin filter now.',
      createdAt: '2026-12-16T09:20:00.000Z',
    },
  ],
};

const ALL_COLLECTIONS = [
  'users',
  'vehicles',
  'workshops',
  'staff',
  'bookings',
  'reminders',
  'chat_threads',
  'chat_messages',
];

class SmartAutoCareStore {
  constructor() {
    this.resetMemory();
    this.seededFirestore = false;
  }

  _getDb() {
    const { db } = initFirebase();
    return db;
  }

  resetMemory() {
    this.memory = {};
    for (const col of ALL_COLLECTIONS) {
      this.memory[col] = structuredClone(SEED_DATA[col]);
    }
  }

  async ensureSeeded() {
    const db = this._getDb();
    if (!db || this.seededFirestore) {
      await this.refreshMetrics();
      return;
    }

    try {
      for (const col of ALL_COLLECTIONS) {
        const snap = await db.collection(col).limit(1).get();
        if (snap.empty) {
          const batch = db.batch();
          for (const item of SEED_DATA[col]) {
            batch.set(db.collection(col).doc(item.id), item);
          }
          await batch.commit();
          logger.info(
            { collection: col, count: SEED_DATA[col].length },
            'Seeded Cloud Firestore collection'
          );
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
      return [...(this.memory[collectionName] || [])];
    }
    const snap = await db.collection(collectionName).get();
    return snap.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }

  async getById(collectionName, id) {
    const db = this._getDb();
    if (!db) {
      return (this.memory[collectionName] || []).find((item) => item.id === id) || null;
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
      if (!this.memory[collectionName]) this.memory[collectionName] = [];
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
      const idx = (this.memory[collectionName] || []).findIndex((item) => item.id === id);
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
      this.memory[collectionName] = (this.memory[collectionName] || []).filter(
        (item) => item.id !== id
      );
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
