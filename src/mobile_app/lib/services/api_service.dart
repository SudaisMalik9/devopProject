import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class SmartAutoCareApi {
  final http.Client _client;

  SmartAutoCareApi({http.Client? client}) : _client = client ?? http.Client();

  Uri _uri(String path) {
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    return Uri.parse('$base$path');
  }

  Future<HealthInfo> fetchHealth() async {
    try {
      final res = await _client
          .get(_uri('/health'))
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        return HealthInfo.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {
      // Fallback to offline demo state when backend is unreachable
    }
    return HealthInfo.offline(AppConfig.localAppVersion);
  }

  Future<List<Vehicle>> fetchVehicles() async {
    final res = await _client
        .get(_uri('/api/vehicles'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception('Failed to load vehicles (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['vehicles'] as List?) ?? [];
    return list
        .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Vehicle> createVehicle(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/vehicles'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 201) {
      throw Exception('Failed to save vehicle: ${res.body}');
    }
    return Vehicle.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> deleteVehicle(String id) async {
    final res = await _client
        .delete(_uri('/api/vehicles/$id'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 204) {
      throw Exception('Failed to delete vehicle (${res.statusCode})');
    }
  }

  Future<List<Workshop>> fetchWorkshops() async {
    final res = await _client
        .get(_uri('/api/workshops'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception('Failed to load workshops (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['workshops'] as List?) ?? [];
    return list
        .map((item) => Workshop.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Workshop> createWorkshop(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/workshops'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 201) {
      throw Exception('Failed to add workshop: ${res.body}');
    }
    return Workshop.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<ServiceBooking>> fetchBookings() async {
    final res = await _client
        .get(_uri('/api/bookings'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception('Failed to load bookings (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['bookings'] as List?) ?? [];
    return list
        .map((item) => ServiceBooking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceBooking> createBooking(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/bookings'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 201) {
      throw Exception('Failed to create booking: ${res.body}');
    }
    return ServiceBooking.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<ServiceBooking> updateBookingStatus(
    String id, {
    required String status,
    String? assignedDriver,
    int? estimatedCost,
  }) async {
    final body = <String, dynamic>{'status': status};
    if (assignedDriver != null) body['assignedDriver'] = assignedDriver;
    if (estimatedCost != null) body['estimatedCost'] = estimatedCost;

    final res = await _client
        .patch(
          _uri('/api/bookings/$id/status'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception('Failed to update booking (${res.statusCode})');
    }
    return ServiceBooking.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<List<MaintenanceReminder>> fetchReminders() async {
    final res = await _client
        .get(_uri('/api/reminders'))
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception('Failed to load reminders (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['reminders'] as List?) ?? [];
    return list
        .map(
          (item) => MaintenanceReminder.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> toggleReminder(String id, bool completed) async {
    await _client
        .patch(
          _uri('/api/reminders/$id'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'completed': completed}),
        )
        .timeout(const Duration(seconds: 6));
  }
}
