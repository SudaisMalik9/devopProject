import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/models.dart';

class SmartAutoCareApi {
  final http.Client _client;
  String? _token;
  AppUser? _currentUser;

  SmartAutoCareApi({http.Client? client}) : _client = client ?? http.Client();

  String? get token => _token;
  AppUser? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _currentUser != null;

  void logout() {
    _token = null;
    _currentUser = null;
  }

  Uri _uri(String path) {
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    return Uri.parse('$base$path');
  }

  Map<String, String> _headers({bool jsonBody = false}) {
    final headers = <String, String>{};
    if (jsonBody) headers['Content-Type'] = 'application/json';
    if (_token != null) headers['Authorization'] = 'Bearer $_token';
    return headers;
  }

  String _extractError(http.Response res, String fallback) {
    try {
      final parsed = jsonDecode(res.body);
      if (parsed is Map && parsed['error'] != null) {
        return parsed['error'].toString();
      }
    } catch (_) {}
    return '$fallback (${res.statusCode})';
  }

  Future<HealthInfo> fetchHealth() async {
    try {
      final res = await _client
          .get(_uri('/health'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        return HealthInfo.fromJson(
          jsonDecode(res.body) as Map<String, dynamic>,
        );
      }
    } catch (_) {}
    return HealthInfo.offline(AppConfig.localAppVersion);
  }

  // ==================== AUTH & RBAC ====================

  Future<AppUser> login(String email, String password) async {
    final res = await _client
        .post(
          _uri('/api/auth/login'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'email': email.trim(), 'password': password}),
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Login failed'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    _token = data['token']?.toString();
    _currentUser = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    return _currentUser!;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required UserRole role,
    String? workshopName,
    String? workshopLocation,
  }) async {
    final res = await _client
        .post(
          _uri('/api/auth/register'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({
            'name': name.trim(),
            'email': email.trim(),
            'password': password,
            'phone': phone.trim(),
            'role': role.apiValue,
            if (workshopName != null && workshopName.isNotEmpty)
              'workshopName': workshopName.trim(),
            if (workshopLocation != null && workshopLocation.isNotEmpty)
              'workshopLocation': workshopLocation.trim(),
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Registration failed'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    _token = data['token']?.toString();
    _currentUser = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    return _currentUser!;
  }

  Future<List<AppUser>> fetchUsers() async {
    final res = await _client
        .get(_uri('/api/auth/users'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load users'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['users'] as List?) ?? [])
        .map((e) => AppUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AppUser> updateUserRole(
    String userId, {
    String? role,
    bool? active,
  }) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = role;
    if (active != null) body['active'] = active;

    final res = await _client
        .patch(
          _uri('/api/auth/users/$userId/role'),
          headers: _headers(jsonBody: true),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to update user'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return AppUser.fromJson(data['user'] as Map<String, dynamic>);
  }

  // ==================== VEHICLES ====================

  Future<List<Vehicle>> fetchVehicles() async {
    final res = await _client
        .get(_uri('/api/vehicles'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load vehicles'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['vehicles'] as List?) ?? [])
        .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Vehicle> createVehicle(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/vehicles'),
          headers: _headers(jsonBody: true),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to save vehicle'));
    }
    return Vehicle.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Vehicle> updateVehicleMileage(String id, int mileage) async {
    final res = await _client
        .patch(
          _uri('/api/vehicles/$id'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'mileage': mileage}),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to update mileage'));
    }
    return Vehicle.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<void> deleteVehicle(String id) async {
    final res = await _client
        .delete(_uri('/api/vehicles/$id'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 204) {
      throw Exception(_extractError(res, 'Failed to delete vehicle'));
    }
  }

  // ==================== WORKSHOPS & STAFF ====================

  Future<List<Workshop>> fetchWorkshops({String? search, String? service}) async {
    final params = <String, String>{};
    if (search != null && search.trim().isNotEmpty) params['search'] = search.trim();
    if (service != null && service.trim().isNotEmpty && service != 'All') {
      params['service'] = service.trim();
    }
    final uri = _uri('/api/workshops').replace(queryParameters: params.isEmpty ? null : params);
    final res = await _client
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load workshops'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['workshops'] as List?) ?? [])
        .map((item) => Workshop.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Workshop> createWorkshop(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/workshops'),
          headers: _headers(jsonBody: true),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to add workshop'));
    }
    return Workshop.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Workshop> setWorkshopVerified(String id, bool verified) async {
    final res = await _client
        .patch(
          _uri('/api/workshops/$id'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'verified': verified}),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to update workshop'));
    }
    return Workshop.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<StaffMember>> fetchStaff() async {
    final res = await _client
        .get(_uri('/api/staff'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load staff'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['staff'] as List?) ?? [])
        .map((e) => StaffMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<StaffMember> addStaff({
    required String name,
    required String role,
    required String phone,
    required String specialty,
  }) async {
    final res = await _client
        .post(
          _uri('/api/staff'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({
            'name': name.trim(),
            'role': role.trim(),
            'phone': phone.trim(),
            'specialty': specialty.trim(),
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to add staff member'));
    }
    return StaffMember.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  // ==================== BOOKINGS & INVOICES ====================

  Future<List<ServiceBooking>> fetchBookings() async {
    final res = await _client
        .get(_uri('/api/bookings'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load bookings'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['bookings'] as List?) ?? [])
        .map((item) => ServiceBooking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ServiceBooking> createBooking(Map<String, dynamic> payload) async {
    final res = await _client
        .post(
          _uri('/api/bookings'),
          headers: _headers(jsonBody: true),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to create booking'));
    }
    return ServiceBooking.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<ServiceBooking> updateBookingStatus(
    String id, {
    required String status,
    String? assignedDriver,
    String? assignedMechanic,
    int? estimatedCost,
    int? pickupMileage,
    String? inspectionNotes,
    String? note,
  }) async {
    final body = <String, dynamic>{'status': status};
    if (assignedDriver != null) body['assignedDriver'] = assignedDriver;
    if (assignedMechanic != null) body['assignedMechanic'] = assignedMechanic;
    if (estimatedCost != null) body['estimatedCost'] = estimatedCost;
    if (pickupMileage != null) body['pickupMileage'] = pickupMileage;
    if (inspectionNotes != null) body['inspectionNotes'] = inspectionNotes;
    if (note != null) body['note'] = note;

    final res = await _client
        .patch(
          _uri('/api/bookings/$id/status'),
          headers: _headers(jsonBody: true),
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to update booking'));
    }
    return ServiceBooking.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<ServiceBooking> payBookingInvoice(String id) async {
    final res = await _client
        .post(_uri('/api/bookings/$id/pay'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Payment failed'));
    }
    return ServiceBooking.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  // ==================== REMINDERS ====================

  Future<List<MaintenanceReminder>> fetchReminders() async {
    final res = await _client
        .get(_uri('/api/reminders'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load reminders'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['reminders'] as List?) ?? [])
        .map((item) => MaintenanceReminder.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> toggleReminder(String id, bool completed) async {
    await _client
        .patch(
          _uri('/api/reminders/$id'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'completed': completed}),
        )
        .timeout(const Duration(seconds: 8));
  }

  // ==================== CHAT & SMART ASSISTANT ====================

  Future<List<ChatThread>> fetchChatThreads() async {
    final res = await _client
        .get(_uri('/api/chat/threads'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load chat threads'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['threads'] as List?) ?? [])
        .map((e) => ChatThread.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatThread> startChatThread({
    required String workshopId,
    required String workshopName,
    String? bookingId,
    String? subject,
  }) async {
    final res = await _client
        .post(
          _uri('/api/chat/threads'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({
            'workshopId': workshopId,
            'workshopName': workshopName,
            if (bookingId != null) 'bookingId': bookingId,
            if (subject != null) 'subject': subject,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to start chat'));
    }
    return ChatThread.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<List<ChatMessage>> fetchChatMessages(String threadId) async {
    final res = await _client
        .get(_uri('/api/chat/threads/$threadId/messages'), headers: _headers())
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Failed to load messages'));
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['messages'] as List?) ?? [])
        .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ChatMessage> sendChatMessage(String threadId, String text) async {
    final res = await _client
        .post(
          _uri('/api/chat/threads/$threadId/messages'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'text': text.trim()}),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 201) {
      throw Exception(_extractError(res, 'Failed to send message'));
    }
    return ChatMessage.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<AssistantReply> askAssistant(String message) async {
    final res = await _client
        .post(
          _uri('/api/chat/assistant'),
          headers: _headers(jsonBody: true),
          body: jsonEncode({'message': message.trim()}),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_extractError(res, 'Assistant unavailable'));
    }
    return AssistantReply.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }
}
