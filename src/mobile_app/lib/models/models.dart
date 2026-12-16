enum UserRole {
  owner('owner', 'Vehicle Owner', 'Manage vehicles, reminders, bookings & chat'),
  workshop('workshop', 'Workshop Manager', 'Approve jobs, manage staff, invoices & chat'),
  driver('driver', 'Driver', 'Handle vehicle pickups, odometer & deliveries'),
  admin('admin', 'Administrator', 'Approve workshops, manage users & DevOps health');

  final String apiValue;
  final String label;
  final String subtitle;
  const UserRole(this.apiValue, this.label, this.subtitle);

  static UserRole fromApi(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'workshop':
        return UserRole.workshop;
      case 'driver':
        return UserRole.driver;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.owner;
    }
  }
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? workshopId;
  final bool active;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.workshopId,
    this.active = true,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      workshopId: json['workshopId']?.toString(),
      active: json['active'] != false,
    );
  }
}

class HealthInfo {
  final String status;
  final String appVersion;
  final String database;
  final int uptimeSeconds;
  final bool online;

  const HealthInfo({
    required this.status,
    required this.appVersion,
    required this.database,
    required this.uptimeSeconds,
    required this.online,
  });

  factory HealthInfo.fromJson(Map<String, dynamic> json) {
    return HealthInfo(
      status: (json['status'] ?? 'ok').toString(),
      appVersion: (json['appVersion'] ?? 'App Version: v1.0.0').toString(),
      database: (json['database'] ?? 'firestore').toString(),
      uptimeSeconds: (json['uptimeSeconds'] as num?)?.toInt() ?? 0,
      online: true,
    );
  }

  factory HealthInfo.offline(String fallbackVersion) {
    return HealthInfo(
      status: 'offline-demo',
      appVersion: fallbackVersion,
      database: 'offline',
      uptimeSeconds: 0,
      online: false,
    );
  }
}

class Vehicle {
  final String id;
  final String registrationNumber;
  final String make;
  final String model;
  final int year;
  final String type;
  final String fuelType;
  final String transmission;
  final int mileage;
  final int nextServiceMileage;
  final String color;
  final String ownerName;

  const Vehicle({
    required this.id,
    required this.registrationNumber,
    required this.make,
    required this.model,
    required this.year,
    required this.type,
    required this.fuelType,
    required this.transmission,
    required this.mileage,
    required this.nextServiceMileage,
    required this.color,
    required this.ownerName,
  });

  String get displayLabel => '$make $model - $registrationNumber';

  double get serviceProgress {
    final start = (nextServiceMileage - 5000).clamp(0, nextServiceMileage);
    final span = (nextServiceMileage - start).clamp(1, 50000);
    return ((mileage - start) / span).clamp(0.0, 1.0);
  }

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    final mileage = (json['mileage'] as num?)?.toInt() ?? 0;
    return Vehicle(
      id: (json['id'] ?? '').toString(),
      registrationNumber: (json['registrationNumber'] ?? '').toString(),
      make: (json['make'] ?? '').toString(),
      model: (json['model'] ?? '').toString(),
      year: (json['year'] as num?)?.toInt() ?? 2022,
      type: (json['type'] ?? 'Car').toString(),
      fuelType: (json['fuelType'] ?? 'Petrol').toString(),
      transmission: (json['transmission'] ?? 'Automatic').toString(),
      mileage: mileage,
      nextServiceMileage:
          (json['nextServiceMileage'] as num?)?.toInt() ?? (mileage + 5000),
      color: (json['color'] ?? 'White').toString(),
      ownerName: (json['ownerName'] ?? 'Vehicle Owner').toString(),
    );
  }
}

class Workshop {
  final String id;
  final String name;
  final String location;
  final String city;
  final String phone;
  final double rating;
  final bool verified;
  final String openHours;
  final List<String> services;

  const Workshop({
    required this.id,
    required this.name,
    required this.location,
    required this.city,
    required this.phone,
    required this.rating,
    required this.verified,
    required this.openHours,
    required this.services,
  });

  factory Workshop.fromJson(Map<String, dynamic> json) {
    final rawServices = json['services'];
    return Workshop(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      city: (json['city'] ?? 'Rawalpindi').toString(),
      phone: (json['phone'] ?? '').toString(),
      rating: (json['rating'] as num?)?.toDouble() ?? 4.5,
      verified: json['verified'] == true,
      openHours: (json['openHours'] ?? '09:00 AM - 08:00 PM').toString(),
      services: rawServices is List
          ? rawServices.map((e) => e.toString()).toList()
          : const ['General Service'],
    );
  }
}

class StaffMember {
  final String id;
  final String workshopId;
  final String name;
  final String role;
  final String phone;
  final String specialty;
  final String status;

  const StaffMember({
    required this.id,
    required this.workshopId,
    required this.name,
    required this.role,
    required this.phone,
    required this.specialty,
    required this.status,
  });

  factory StaffMember.fromJson(Map<String, dynamic> json) {
    return StaffMember(
      id: (json['id'] ?? '').toString(),
      workshopId: (json['workshopId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      role: (json['role'] ?? 'Mechanic').toString(),
      phone: (json['phone'] ?? '').toString(),
      specialty: (json['specialty'] ?? '').toString(),
      status: (json['status'] ?? 'Available').toString(),
    );
  }
}

class BookingTimelineEvent {
  final String status;
  final String updatedBy;
  final String role;
  final String note;
  final String timestamp;

  const BookingTimelineEvent({
    required this.status,
    required this.updatedBy,
    required this.role,
    required this.note,
    required this.timestamp,
  });

  factory BookingTimelineEvent.fromJson(Map<String, dynamic> json) {
    return BookingTimelineEvent(
      status: (json['status'] ?? '').toString(),
      updatedBy: (json['updatedBy'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      timestamp: (json['timestamp'] ?? '').toString(),
    );
  }
}

class InvoiceItem {
  final String description;
  final int cost;

  const InvoiceItem({required this.description, required this.cost});

  factory InvoiceItem.fromJson(Map<String, dynamic> json) {
    return InvoiceItem(
      description: (json['description'] ?? 'Service Item').toString(),
      cost: (json['cost'] as num?)?.toInt() ?? 0,
    );
  }
}

class ServiceBooking {
  final String id;
  final String vehicleLabel;
  final String ownerName;
  final String workshopId;
  final String workshopName;
  final String workshopLocation;
  final String serviceType;
  final String date;
  final String timeSlot;
  final String remarks;
  final String status;
  final String assignedDriver;
  final String assignedMechanic;
  final String pickupLocation;
  final int? pickupMileage;
  final String inspectionNotes;
  final int estimatedCost;
  final String invoiceStatus;
  final List<InvoiceItem> invoiceItems;
  final List<BookingTimelineEvent> timeline;

  const ServiceBooking({
    required this.id,
    required this.vehicleLabel,
    required this.ownerName,
    required this.workshopId,
    required this.workshopName,
    required this.workshopLocation,
    required this.serviceType,
    required this.date,
    required this.timeSlot,
    required this.remarks,
    required this.status,
    required this.assignedDriver,
    required this.assignedMechanic,
    required this.pickupLocation,
    this.pickupMileage,
    required this.inspectionNotes,
    required this.estimatedCost,
    required this.invoiceStatus,
    required this.invoiceItems,
    required this.timeline,
  });

  factory ServiceBooking.fromJson(Map<String, dynamic> json) {
    final rawItems = json['invoiceItems'] as List?;
    final rawTimeline = json['timeline'] as List?;
    return ServiceBooking(
      id: (json['id'] ?? '').toString(),
      vehicleLabel: (json['vehicleLabel'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? 'Vehicle Owner').toString(),
      workshopId: (json['workshopId'] ?? 'ws-2001').toString(),
      workshopName: (json['workshopName'] ?? '').toString(),
      workshopLocation: (json['workshopLocation'] ?? '').toString(),
      serviceType: (json['serviceType'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      timeSlot: (json['timeSlot'] ?? '').toString(),
      remarks: (json['remarks'] ?? '').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      assignedDriver: (json['assignedDriver'] ?? 'Unassigned').toString(),
      assignedMechanic: (json['assignedMechanic'] ?? 'Unassigned').toString(),
      pickupLocation:
          (json['pickupLocation'] ?? 'Customer Address, Rawalpindi').toString(),
      pickupMileage: (json['pickupMileage'] as num?)?.toInt(),
      inspectionNotes: (json['inspectionNotes'] ?? '').toString(),
      estimatedCost: (json['estimatedCost'] as num?)?.toInt() ?? 6500,
      invoiceStatus: (json['invoiceStatus'] ?? 'Pending').toString(),
      invoiceItems: rawItems != null
          ? rawItems
              .map((e) => InvoiceItem.fromJson(e as Map<String, dynamic>))
              .toList()
          : const [],
      timeline: rawTimeline != null
          ? rawTimeline
              .map(
                (e) => BookingTimelineEvent.fromJson(e as Map<String, dynamic>),
              )
              .toList()
          : const [],
    );
  }
}

class MaintenanceReminder {
  final String id;
  final String vehicleLabel;
  final String title;
  final int dueMileage;
  final String dueDate;
  final String priority;
  final bool completed;

  const MaintenanceReminder({
    required this.id,
    required this.vehicleLabel,
    required this.title,
    required this.dueMileage,
    required this.dueDate,
    required this.priority,
    required this.completed,
  });

  factory MaintenanceReminder.fromJson(Map<String, dynamic> json) {
    return MaintenanceReminder(
      id: (json['id'] ?? '').toString(),
      vehicleLabel: (json['vehicleLabel'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      dueMileage: (json['dueMileage'] as num?)?.toInt() ?? 0,
      dueDate: (json['dueDate'] ?? '').toString(),
      priority: (json['priority'] ?? 'Medium').toString(),
      completed: json['completed'] == true,
    );
  }
}

class ChatThread {
  final String id;
  final String? bookingId;
  final String ownerId;
  final String ownerName;
  final String workshopId;
  final String workshopName;
  final String subject;
  final String lastMessage;
  final String updatedAt;

  const ChatThread({
    required this.id,
    this.bookingId,
    required this.ownerId,
    required this.ownerName,
    required this.workshopId,
    required this.workshopName,
    required this.subject,
    required this.lastMessage,
    required this.updatedAt,
  });

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    return ChatThread(
      id: (json['id'] ?? '').toString(),
      bookingId: json['bookingId']?.toString(),
      ownerId: (json['ownerId'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      workshopId: (json['workshopId'] ?? '').toString(),
      workshopName: (json['workshopName'] ?? '').toString(),
      subject: (json['subject'] ?? '').toString(),
      lastMessage: (json['lastMessage'] ?? '').toString(),
      updatedAt: (json['updatedAt'] ?? '').toString(),
    );
  }
}

class ChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String text;
  final String createdAt;

  const ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: (json['id'] ?? '').toString(),
      threadId: (json['threadId'] ?? '').toString(),
      senderId: (json['senderId'] ?? '').toString(),
      senderName: (json['senderName'] ?? '').toString(),
      senderRole: (json['senderRole'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
    );
  }
}

class AssistantReply {
  final String reply;
  final String recommendedService;
  final String estimatedCostRangePkr;
  final String urgency;
  final Workshop? suggestedWorkshop;

  const AssistantReply({
    required this.reply,
    required this.recommendedService,
    required this.estimatedCostRangePkr,
    required this.urgency,
    this.suggestedWorkshop,
  });

  factory AssistantReply.fromJson(Map<String, dynamic> json) {
    final ws = json['suggestedWorkshop'];
    return AssistantReply(
      reply: (json['reply'] ?? '').toString(),
      recommendedService: (json['recommendedService'] ?? 'General Service').toString(),
      estimatedCostRangePkr: (json['estimatedCostRangePkr'] ?? '6,500 - 15,000').toString(),
      urgency: (json['urgency'] ?? 'Medium').toString(),
      suggestedWorkshop:
          ws is Map<String, dynamic> ? Workshop.fromJson(ws) : null,
    );
  }
}
