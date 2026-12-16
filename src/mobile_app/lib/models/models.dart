enum UserRole {
  owner('Vehicle Owner', 'Manage vehicles, reminders & book services'),
  workshop('Workshop Manager', 'Approve requests, manage jobs & invoices'),
  driver('Driver', 'Handle vehicle pickup & delivery updates'),
  admin('Administrator', 'Monitor workshops, stats & DevOps health');

  final String label;
  final String subtitle;
  const UserRole(this.label, this.subtitle);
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
      database: 'local-cache',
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

class ServiceBooking {
  final String id;
  final String vehicleLabel;
  final String ownerName;
  final String workshopName;
  final String workshopLocation;
  final String serviceType;
  final String date;
  final String timeSlot;
  final String remarks;
  final String status;
  final String assignedDriver;
  final String pickupLocation;
  final int estimatedCost;
  final String invoiceStatus;

  const ServiceBooking({
    required this.id,
    required this.vehicleLabel,
    required this.ownerName,
    required this.workshopName,
    required this.workshopLocation,
    required this.serviceType,
    required this.date,
    required this.timeSlot,
    required this.remarks,
    required this.status,
    required this.assignedDriver,
    required this.pickupLocation,
    required this.estimatedCost,
    required this.invoiceStatus,
  });

  factory ServiceBooking.fromJson(Map<String, dynamic> json) {
    return ServiceBooking(
      id: (json['id'] ?? '').toString(),
      vehicleLabel: (json['vehicleLabel'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? 'Vehicle Owner').toString(),
      workshopName: (json['workshopName'] ?? '').toString(),
      workshopLocation: (json['workshopLocation'] ?? '').toString(),
      serviceType: (json['serviceType'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      timeSlot: (json['timeSlot'] ?? '').toString(),
      remarks: (json['remarks'] ?? '').toString(),
      status: (json['status'] ?? 'Pending').toString(),
      assignedDriver: (json['assignedDriver'] ?? 'Unassigned').toString(),
      pickupLocation:
          (json['pickupLocation'] ?? 'Customer Address, Rawalpindi').toString(),
      estimatedCost: (json['estimatedCost'] as num?)?.toInt() ?? 6500,
      invoiceStatus: (json['invoiceStatus'] ?? 'Pending').toString(),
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
