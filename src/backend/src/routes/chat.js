const express = require('express');
const { store } = require('../repositories/store');
const { requireAuth, optionalAuth } = require('../middleware/auth');

const router = express.Router();

function buildAssistantResponse(prompt, workshops) {
  const q = String(prompt || '').toLowerCase();
  const topWorkshop =
    workshops.find((w) => w.verified) ||
    workshops[0] || {
      id: 'ws-2001',
      name: 'AutoCare Premium Workshop',
      location: 'Saddar, Rawalpindi',
    };

  if (q.includes('brake') || q.includes('squeak') || q.includes('grind') || q.includes('stop')) {
    return {
      reply:
        'Squeaking or grinding brakes usually indicate worn brake pads or glazed rotors. Driving too long can damage the discs.\n\n• Recommended Service: Brake Service & Rotor Inspection\n• Estimated Cost: PKR 8,500 – 14,500\n• Urgency: High (inspect within 200 km)\n• Top Match: ' +
        `${topWorkshop.name} (${topWorkshop.location})`,
      recommendedService: 'Brake Service',
      estimatedCostRangePkr: '8,500 - 14,500',
      urgency: 'High',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  if (q.includes('oil') || q.includes('service') || q.includes('mileage') || q.includes('km')) {
    return {
      reply:
        'For Pakistani road & climate conditions, replace fully synthetic 5W-30 oil every 5,000–7,000 km along with the oil filter, and clean the air filter.\n\n• Recommended Service: Oil Change / General Service\n• Estimated Cost: PKR 6,500 – 10,000\n• Tip: Log your current odometer reading in My Vehicles so our worker microservice tracks your next threshold automatically!',
      recommendedService: 'Oil Change',
      estimatedCostRangePkr: '6,500 - 10,000',
      urgency: 'Medium',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  if (q.includes('ac') || q.includes('cool') || q.includes('air') || q.includes('heat')) {
    return {
      reply:
        'Weak AC cooling is commonly caused by low R-134a refrigerant, a clogged cabin filter, or a dirty condenser coil.\n\n• Recommended Service: AC Service & Gas Refill\n• Estimated Cost: PKR 4,500 – 9,500\n• Urgency: Medium\n• Top Match: ' +
        `${topWorkshop.name} (${topWorkshop.location})`,
      recommendedService: 'AC Service',
      estimatedCostRangePkr: '4,500 - 9,500',
      urgency: 'Medium',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  if (q.includes('engine') || q.includes('smoke') || q.includes('overheat') || q.includes('check')) {
    return {
      reply:
        'Engine warning lights, overheating, or unusual smoke require an OBD-II diagnostic scan immediately to prevent head-gasket damage.\n\n• Immediate Action: Stop driving if temperature gauge enters red\n• Recommended Service: Engine Repair & OBD-II Scan\n• Estimated Cost: PKR 5,000 – 25,000 (after diagnostics)\n• We can arrange a Smart Auto Care Driver pickup directly from your location!',
      recommendedService: 'Engine Repair',
      estimatedCostRangePkr: '5,000 - 25,000',
      urgency: 'Critical',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  if (q.includes('battery') || q.includes('start') || q.includes('electric') || q.includes('light')) {
    return {
      reply:
        'Slow cranking or flickering dashboard lights point to a weak 12V battery or alternator charging issue.\n\n• Recommended Service: Electrical Repair & Battery Load Test\n• Estimated Cost: PKR 2,500 – 18,000\n• Urgency: High',
      recommendedService: 'Electrical Repair',
      estimatedCostRangePkr: '2,500 - 18,000',
      urgency: 'High',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  if (q.includes('tyre') || q.includes('tire') || q.includes('vibrat') || q.includes('align')) {
    return {
      reply:
        'Steering vibration above 80 km/h or pulling to one side typically means wheel balancing & alignment are needed.\n\n• Recommended Service: Tyre Service & 3D Alignment\n• Estimated Cost: PKR 3,000 – 5,500\n• Urgency: Medium',
      recommendedService: 'Tyre Service',
      estimatedCostRangePkr: '3,000 - 5,500',
      urgency: 'Medium',
      suggestedWorkshop: topWorkshop,
      quickAction: 'book_service',
    };
  }

  return {
    reply:
      'Hi! I am the **Smart Auto Care Assistant**. Ask me about:\n• Car symptoms (e.g. "brakes squeaking", "engine overheating", "AC not cooling", "battery weak")\n• Service pricing estimates in PKR\n• Scheduled oil change & mileage maintenance intervals\n• Recommended verified workshops near Rawalpindi\n\nDescribe what your car is doing and I will diagnose it and help you book a verified workshop!',
    recommendedService: 'General Service',
    estimatedCostRangePkr: '6,500 - 15,000',
    urgency: 'Low',
    suggestedWorkshop: topWorkshop,
    quickAction: 'book_service',
  };
}

// Smart Auto Care Diagnostic & Maintenance Assistant
router.post('/assistant', optionalAuth, async (req, res, next) => {
  try {
    const { message } = req.body || {};
    if (!message || !String(message).trim()) {
      return res.status(400).json({ error: 'message is required.' });
    }
    const workshops = await store.list('workshops');
    const result = buildAssistantResponse(message, workshops);
    return res.json({
      ...result,
      timestamp: new Date().toISOString(),
    });
  } catch (err) {
    return next(err);
  }
});

// List chat threads scoped by authenticated user's role (RBAC)
router.get('/threads', requireAuth, async (req, res, next) => {
  try {
    let threads = await store.list('chat_threads');
    if (req.user.role === 'owner') {
      threads = threads.filter((t) => t.ownerId === req.user.id);
    } else if (req.user.role === 'workshop' && req.user.workshopId) {
      threads = threads.filter((t) => t.workshopId === req.user.workshopId);
    } else if (req.user.role === 'driver') {
      const bookings = await store.list('bookings');
      const driverBookingIds = new Set(
        bookings
          .filter((b) =>
            (b.assignedDriver || '').toLowerCase().includes((req.user.name || '').toLowerCase())
          )
          .map((b) => b.id)
      );
      threads = threads.filter(
        (t) =>
          (t.bookingId && driverBookingIds.has(t.bookingId)) ||
          (req.user.workshopId && t.workshopId === req.user.workshopId)
      );
    }

    threads.sort((a, b) => String(b.updatedAt || '').localeCompare(String(a.updatedAt || '')));
    return res.json({ count: threads.length, threads });
  } catch (err) {
    return next(err);
  }
});

// Start or return existing chat thread between Vehicle Owner and Workshop
router.post('/threads', requireAuth, async (req, res, next) => {
  try {
    const { workshopId, workshopName, bookingId = null, subject } = req.body || {};
    if (!workshopId || !workshopName) {
      return res.status(400).json({ error: 'workshopId and workshopName are required.' });
    }

    const existing = await store.list('chat_threads');
    const found = existing.find(
      (t) =>
        t.ownerId === req.user.id &&
        t.workshopId === workshopId &&
        (bookingId ? t.bookingId === bookingId : true)
    );
    if (found) {
      return res.json(found);
    }

    const thread = await store.create(
      'chat_threads',
      {
        bookingId,
        ownerId: req.user.id,
        ownerName: req.user.name,
        workshopId,
        workshopName: String(workshopName).trim(),
        subject: String(subject || `Chat with ${workshopName}`).trim(),
        lastMessage: 'Conversation started',
      },
      'thr'
    );

    return res.status(201).json(thread);
  } catch (err) {
    return next(err);
  }
});

// Fetch messages for a thread (with RBAC ownership check)
router.get('/threads/:id/messages', requireAuth, async (req, res, next) => {
  try {
    const thread = await store.getById('chat_threads', req.params.id);
    if (!thread) {
      return res.status(404).json({ error: 'Chat thread not found.' });
    }

    const allowed =
      req.user.role === 'admin' ||
      thread.ownerId === req.user.id ||
      (req.user.workshopId && thread.workshopId === req.user.workshopId);

    if (!allowed) {
      return res.status(403).json({ error: 'You do not have access to this conversation.' });
    }

    const allMessages = await store.list('chat_messages');
    const messages = allMessages
      .filter((m) => m.threadId === thread.id)
      .sort((a, b) => String(a.createdAt || '').localeCompare(String(b.createdAt || '')));

    return res.json({ thread, count: messages.length, messages });
  } catch (err) {
    return next(err);
  }
});

// Send a message into a thread
router.post('/threads/:id/messages', requireAuth, async (req, res, next) => {
  try {
    const thread = await store.getById('chat_threads', req.params.id);
    if (!thread) {
      return res.status(404).json({ error: 'Chat thread not found.' });
    }

    const allowed =
      req.user.role === 'admin' ||
      thread.ownerId === req.user.id ||
      (req.user.workshopId && thread.workshopId === req.user.workshopId);

    if (!allowed) {
      return res.status(403).json({ error: 'You do not have access to send messages here.' });
    }

    const { text } = req.body || {};
    if (!text || !String(text).trim()) {
      return res.status(400).json({ error: 'Message text is required.' });
    }

    const cleanText = String(text).trim();
    const message = await store.create(
      'chat_messages',
      {
        threadId: thread.id,
        senderId: req.user.id,
        senderName: req.user.name,
        senderRole: req.user.role,
        text: cleanText,
      },
      'msg'
    );

    await store.update('chat_threads', thread.id, {
      lastMessage: cleanText,
    });

    return res.status(201).json(message);
  } catch (err) {
    return next(err);
  }
});

module.exports = router;
