import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'add_vehicle_screen.dart';
import 'book_service_screen.dart';

class HomeShell extends StatefulWidget {
  final UserRole role;
  final SmartAutoCareApi api;

  const HomeShell({
    super.key,
    required this.role,
    required this.api,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _loading = true;
  String? _error;

  HealthInfo _health = HealthInfo.offline(AppConfig.localAppVersion);
  List<Vehicle> _vehicles = [];
  List<Workshop> _workshops = [];
  List<ServiceBooking> _bookings = [];
  List<MaintenanceReminder> _reminders = [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        widget.api.fetchHealth(),
        widget.api.fetchVehicles(),
        widget.api.fetchWorkshops(),
        widget.api.fetchBookings(),
        widget.api.fetchReminders(),
      ]);

      if (!mounted) return;
      setState(() {
        _health = results[0] as HealthInfo;
        _vehicles = results[1] as List<Vehicle>;
        _workshops = results[2] as List<Workshop>;
        _bookings = results[3] as List<ServiceBooking>;
        _reminders = results[4] as List<MaintenanceReminder>;
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = 'Backend unreachable (${AppConfig.apiBaseUrl}). Start API or configure URL.';
        _loading = false;
      });
    }
  }

  Future<void> _openAddVehicle() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddVehicleScreen(api: widget.api)),
    );
    if (created == true) {
      await _loadAll();
    }
  }

  Future<void> _openBookService({Workshop? workshop}) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BookServiceScreen(
          api: widget.api,
          vehicles: _vehicles,
          workshops: _workshops,
          initialWorkshop: workshop,
        ),
      ),
    );
    if (created == true) {
      await _loadAll();
    }
  }

  Future<void> _advanceJobStatus(
    ServiceBooking booking,
    String nextStatus, {
    String? driver,
  }) async {
    try {
      await widget.api.updateBookingStatus(
        booking.id,
        status: nextStatus,
        assignedDriver: driver,
      );
      await _loadAll();
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status update failed: $err')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      _buildOverviewTab(),
      _buildVehiclesTab(),
      _buildWorkshopsTab(),
      _buildBookingsTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.role.label),
            Text(
              '${_health.appVersion} • ${_health.database}',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh live data',
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: _error != null
                  ? _buildErrorBanner()
                  : tabs[_tabIndex],
            ),
      floatingActionButton: _tabIndex == 1
          ? FloatingActionButton.extended(
              onPressed: _openAddVehicle,
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Vehicle'),
            )
          : (_tabIndex == 2 || _tabIndex == 3)
              ? FloatingActionButton.extended(
                  onPressed: () => _openBookService(),
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Book Service'),
                )
              : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car_rounded),
            label: 'Vehicles',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront_rounded),
            label: 'Workshops',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_circle_outlined),
            selectedIcon: Icon(Icons.build_circle_rounded),
            label: 'Jobs',
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.cloud_off_rounded, size: 56, color: Colors.orange),
        const SizedBox(height: 12),
        Text(
          _error ?? 'Connection issue',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppTheme.navy),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _loadAll,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Retry Connection'),
        ),
      ],
    );
  }

  Widget _buildOverviewTab() {
    final activeJobs = _bookings
        .where((b) => b.status != 'Completed' && b.status != 'Cancelled')
        .length;
    final openReminders = _reminders.where((r) => !r.completed).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _StatTile(
              label: 'Vehicles',
              value: '${_vehicles.length}',
              icon: Icons.directions_car_rounded,
            ),
            _StatTile(
              label: 'Active Jobs',
              value: '$activeJobs',
              icon: Icons.build_rounded,
            ),
            _StatTile(
              label: 'Workshops',
              value: '${_workshops.length}',
              icon: Icons.store_mall_directory_rounded,
            ),
            _StatTile(
              label: 'Reminders',
              value: '${openReminders.length}',
              icon: Icons.notifications_active_rounded,
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Upcoming Maintenance Reminders',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppTheme.navy,
          ),
        ),
        const SizedBox(height: 10),
        if (_reminders.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('No maintenance reminders scheduled.'),
            ),
          )
        else
          ..._reminders.map(
            (r) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: CheckboxListTile(
                value: r.completed,
                title: Text(
                  r.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration:
                        r.completed ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  '${r.vehicleLabel} • Due ${r.dueDate} (${r.dueMileage} km)',
                ),
                onChanged: (checked) async {
                  await widget.api.toggleReminder(r.id, checked ?? false);
                  await _loadAll();
                },
              ),
            ),
          ),
        const SizedBox(height: 16),
        Card(
          child: ListTile(
            leading: const Icon(
              Icons.verified_user_rounded,
              color: AppTheme.primaryBlue,
            ),
            title: const Text(
              'DevOps Live System Status',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${_health.appVersion}\nDatabase: ${_health.database} • Uptime: ${_health.uptimeSeconds}s',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVehiclesTab() {
    if (_vehicles.isEmpty) {
      return const Center(child: Text('No vehicles registered yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _vehicles.length,
      itemBuilder: (context, idx) {
        final v = _vehicles[idx];
        final remaining = (v.nextServiceMileage - v.mileage).clamp(0, 10000);
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.lightBlue,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.directions_car_filled_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${v.make} ${v.model} (${v.year})',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.navy,
                            ),
                          ),
                          Text(
                            '${v.registrationNumber} • ${v.fuelType} • ${v.transmission}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      onPressed: () async {
                        await widget.api.deleteVehicle(v.id);
                        await _loadAll();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Mileage: ${v.mileage} km  |  Next service in $remaining km',
                  style: const TextStyle(fontSize: 12, color: AppTheme.navy),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWorkshopsTab() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _workshops.length,
      itemBuilder: (context, idx) {
        final w = _workshops[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        w.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                        const SizedBox(width: 3),
                        Text(
                          w.rating.toStringAsFixed(1),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${w.location} • ${w.openHours}',
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: w.services
                      .map(
                        (s) => Chip(
                          label: Text(s, style: const TextStyle(fontSize: 11)),
                          backgroundColor: AppTheme.lightBlue,
                          side: BorderSide.none,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _openBookService(workshop: w),
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: const Text('Book Service'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookingsTab() {
    if (_bookings.isEmpty) {
      return const Center(child: Text('No service bookings yet.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _bookings.length,
      itemBuilder: (context, idx) {
        final b = _bookings[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${b.serviceType} • ${b.vehicleLabel}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
                    _StatusBadge(status: b.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${b.workshopName} (${b.workshopLocation})',
                  style: const TextStyle(fontSize: 13, color: Colors.blueGrey),
                ),
                const SizedBox(height: 4),
                Text(
                  'Schedule: ${b.date} at ${b.timeSlot} • Driver: ${b.assignedDriver}',
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
                ),
                const SizedBox(height: 4),
                Text(
                  'Invoice: PKR ${b.estimatedCost} (${b.invoiceStatus})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.navy,
                  ),
                ),
                if (widget.role != UserRole.owner && b.status != 'Completed') ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      if (b.status == 'Pending')
                        OutlinedButton(
                          onPressed: () => _advanceJobStatus(
                            b,
                            'Confirmed',
                            driver: 'Bilal Ahmed',
                          ),
                          child: const Text('Confirm & Assign Driver'),
                        ),
                      if (b.status == 'Confirmed')
                        OutlinedButton(
                          onPressed: () => _advanceJobStatus(b, 'Picked Up'),
                          child: const Text('Mark Picked Up'),
                        ),
                      if (b.status == 'Picked Up' || b.status == 'Confirmed')
                        OutlinedButton(
                          onPressed: () => _advanceJobStatus(b, 'In Progress'),
                          child: const Text('Start Repair'),
                        ),
                      if (b.status == 'In Progress')
                        ElevatedButton(
                          onPressed: () => _advanceJobStatus(b, 'Completed'),
                          child: const Text('Complete & Issue Invoice'),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: AppTheme.primaryBlue, size: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg = AppTheme.lightBlue;
    Color fg = AppTheme.primaryBlue;

    if (status == 'Completed') {
      bg = const Color(0xFFE6F4EA);
      fg = const Color(0xFF1E7E34);
    } else if (status == 'In Progress') {
      bg = const Color(0xFFFFF4E5);
      fg = const Color(0xFFB26A00);
    } else if (status == 'Cancelled') {
      bg = const Color(0xFFFDECEA);
      fg = const Color(0xFFC62828);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }
}
