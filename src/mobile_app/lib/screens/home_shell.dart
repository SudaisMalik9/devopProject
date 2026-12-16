import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'add_vehicle_screen.dart';
import 'book_service_screen.dart';
import 'chat_hub_screen.dart';
import 'job_tracking_screen.dart';

class HomeShell extends StatefulWidget {
  final AppUser user;
  final SmartAutoCareApi api;

  const HomeShell({
    super.key,
    required this.user,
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
  List<StaffMember> _staff = [];
  List<AppUser> _users = [];

  String _workshopSearch = '';
  String _selectedServiceFilter = 'All';

  UserRole get _role => widget.user.role;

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
      final futures = <Future<dynamic>>[
        widget.api.fetchHealth(),
        widget.api.fetchVehicles(),
        widget.api.fetchWorkshops(),
        widget.api.fetchBookings(),
        widget.api.fetchReminders(),
      ];

      if (_role == UserRole.workshop || _role == UserRole.admin) {
        futures.add(widget.api.fetchStaff());
      }
      if (_role == UserRole.admin) {
        futures.add(widget.api.fetchUsers());
      }

      final results = await Future.wait<dynamic>(futures);
      if (!mounted) return;
      setState(() {
        _health = results[0] as HealthInfo;
        _vehicles = results[1] as List<Vehicle>;
        _workshops = results[2] as List<Workshop>;
        _bookings = results[3] as List<ServiceBooking>;
        _reminders = results[4] as List<MaintenanceReminder>;
        if (_role == UserRole.workshop || _role == UserRole.admin) {
          _staff = results[5] as List<StaffMember>;
        }
        if (_role == UserRole.admin) {
          _users = results[6] as List<AppUser>;
        }
        _loading = false;
      });
    } catch (err) {
      if (!mounted) return;
      setState(() {
        _error = err.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openAddVehicle() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddVehicleScreen(api: widget.api)),
    );
    if (created == true) await _loadAll();
  }

  Future<void> _openBookService({
    Workshop? workshop,
    String? serviceType,
  }) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BookServiceScreen(
          api: widget.api,
          vehicles: _vehicles,
          workshops: _workshops,
          initialWorkshop: workshop,
          initialService: serviceType,
        ),
      ),
    );
    if (created == true) await _loadAll();
  }

  Future<void> _openJobTracking(ServiceBooking booking) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => JobTrackingScreen(
          booking: booking,
          user: widget.user,
          api: widget.api,
          staff: _staff,
        ),
      ),
    );
    await _loadAll();
  }

  Future<void> _updateOdometerDialog(Vehicle vehicle) async {
    final controller = TextEditingController(text: vehicle.mileage.toString());
    final km = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Odometer (${vehicle.registrationNumber})'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Current Mileage (km)',
            prefixIcon: Icon(Icons.speed_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, int.tryParse(controller.text.trim())),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (km != null && km >= 0) {
      await widget.api.updateVehicleMileage(vehicle.id, km);
      await _loadAll();
    }
  }

  Future<void> _addStaffDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+92-300-');
    final specCtrl = TextEditingController(text: 'Engine & Diagnostics');
    String role = 'Mechanic';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Workshop Staff'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const ['Mechanic', 'Senior Mechanic', 'Driver', 'Electrician']
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) => role = v ?? 'Mechanic',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: specCtrl,
                decoration: const InputDecoration(labelText: 'Specialty'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add Staff'),
          ),
        ],
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await widget.api.addStaff(
        name: nameCtrl.text.trim(),
        role: role,
        phone: phoneCtrl.text.trim(),
        specialty: specCtrl.text.trim(),
      );
      await _loadAll();
    }
  }

  Future<void> _startChatWithWorkshop(Workshop w) async {
    try {
      final thread = await widget.api.startChatThread(
        workshopId: w.id,
        workshopName: w.name,
        subject: 'Service Inquiry — ${w.name}',
      );
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => ChatConversationScreen(
            thread: thread,
            user: widget.user,
            api: widget.api,
          ),
        ),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _logout() {
    widget.api.logout();
    Navigator.pop(context);
  }

  List<NavigationDestination> get _navDestinations {
    switch (_role) {
      case UserRole.owner:
        return const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Home',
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
            icon: Icon(Icons.track_changes_outlined),
            selectedIcon: Icon(Icons.track_changes_rounded),
            label: 'Track',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'Chat & AI',
          ),
        ];
      case UserRole.workshop:
        return const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_circle_outlined),
            selectedIcon: Icon(Icons.build_circle_rounded),
            label: 'Jobs',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: 'Staff',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Messages',
          ),
        ];
      case UserRole.driver:
        return const [
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping_rounded),
            label: 'Pickups',
          ),
          NavigationDestination(
            icon: Icon(Icons.task_alt_outlined),
            selectedIcon: Icon(Icons.task_alt_rounded),
            label: 'Completed',
          ),
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Chat & AI',
          ),
        ];
      case UserRole.admin:
        return const [
          NavigationDestination(
            icon: Icon(Icons.admin_panel_settings_outlined),
            selectedIcon: Icon(Icons.admin_panel_settings_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified_rounded),
            label: 'Workshops',
          ),
          NavigationDestination(
            icon: Icon(Icons.manage_accounts_outlined),
            selectedIcon: Icon(Icons.manage_accounts_rounded),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_circle_outlined),
            selectedIcon: Icon(Icons.build_circle_rounded),
            label: 'All Jobs',
          ),
        ];
    }
  }

  Widget _buildActiveTab() {
    switch (_role) {
      case UserRole.owner:
        switch (_tabIndex) {
          case 0:
            return _buildOverviewTab();
          case 1:
            return _buildVehiclesTab();
          case 2:
            return _buildWorkshopsTab();
          case 3:
            return _buildBookingsTab();
          default:
            return ChatHubScreen(
              user: widget.user,
              api: widget.api,
              workshops: _workshops,
              onQuickBook: (w, svc) =>
                  _openBookService(workshop: w, serviceType: svc),
            );
        }
      case UserRole.workshop:
        switch (_tabIndex) {
          case 0:
            return _buildOverviewTab();
          case 1:
            return _buildBookingsTab();
          case 2:
            return _buildStaffTab();
          default:
            return ChatHubScreen(
              user: widget.user,
              api: widget.api,
              workshops: _workshops,
            );
        }
      case UserRole.driver:
        switch (_tabIndex) {
          case 0:
            return _buildBookingsTab(onlyActive: true);
          case 1:
            return _buildBookingsTab(onlyCompleted: true);
          default:
            return ChatHubScreen(
              user: widget.user,
              api: widget.api,
              workshops: _workshops,
            );
        }
      case UserRole.admin:
        switch (_tabIndex) {
          case 0:
            return _buildOverviewTab();
          case 1:
            return _buildWorkshopsTab(adminApprovalMode: true);
          case 2:
            return _buildUsersRbacTab();
          default:
            return _buildBookingsTab();
        }
    }
  }

  Widget? _buildFab() {
    if (_role == UserRole.owner && _tabIndex == 1) {
      return FloatingActionButton.extended(
        onPressed: _openAddVehicle,
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Vehicle'),
      );
    }
    if (_role == UserRole.owner && (_tabIndex == 2 || _tabIndex == 3)) {
      return FloatingActionButton.extended(
        onPressed: () => _openBookService(),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.calendar_month_rounded),
        label: const Text('Book Service'),
      );
    }
    if (_role == UserRole.workshop && _tabIndex == 2) {
      return FloatingActionButton.extended(
        onPressed: _addStaffDialog,
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Staff'),
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.user.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              '${_role.label} • ${_health.appVersion}',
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
            tooltip: 'Refresh',
            onPressed: _loadAll,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorBanner()
              : _buildActiveTab(),
      floatingActionButton: _buildFab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: _navDestinations,
      ),
    );
  }

  Widget _buildErrorBanner() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 52, color: Colors.orange),
            const SizedBox(height: 12),
            Text(_error ?? 'Connection error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _loadAll,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    final activeJobs = _bookings
        .where((b) => b.status != 'Completed' && b.status != 'Cancelled')
        .length;
    final revenue = _bookings
        .where((b) => b.status == 'Completed' || b.invoiceStatus == 'Paid')
        .fold<int>(0, (sum, b) => sum + b.estimatedCost);

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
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
                icon: Icons.storefront_rounded,
              ),
              _StatTile(
                label: 'Revenue (PKR)',
                value: '$revenue',
                icon: Icons.payments_rounded,
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_role == UserRole.owner) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openBookService(),
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: const Text('Book Service'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: () => setState(() => _tabIndex = 4),
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('AI Mechanic'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
          ],
          const Text(
            'Maintenance Reminders',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.navy,
            ),
          ),
          const SizedBox(height: 8),
          ..._reminders.map(
            (r) => Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 8),
              child: CheckboxListTile(
                value: r.completed,
                title: Text(
                  r.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration: r.completed ? TextDecoration.lineThrough : null,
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
          const SizedBox(height: 12),
          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(
                Icons.verified_user_rounded,
                color: AppTheme.primaryBlue,
              ),
              title: const Text(
                'Live DevOps & Firebase Status',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${_health.appVersion}\nDatabase: ${_health.database.toUpperCase()} • Uptime: ${_health.uptimeSeconds}s',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehiclesTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _vehicles.length,
        itemBuilder: (_, idx) {
          final v = _vehicles[idx];
          final remaining = (v.nextServiceMileage - v.mileage).clamp(0, 20000);
          return Card(
            color: Colors.white,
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
                        tooltip: 'Update Mileage',
                        onPressed: () => _updateOdometerDialog(v),
                        icon: const Icon(
                          Icons.speed_rounded,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete Vehicle',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () async {
                          await widget.api.deleteVehicle(v.id);
                          await _loadAll();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: v.serviceProgress,
                    backgroundColor: AppTheme.lightBlue,
                    color: remaining <= 2000
                        ? Colors.orange
                        : AppTheme.primaryBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Odometer: ${v.mileage} km  •  Next Service: ${v.nextServiceMileage} km ($remaining km left)',
                    style: const TextStyle(fontSize: 12, color: AppTheme.navy),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildWorkshopsTab({bool adminApprovalMode = false}) {
    final filtered = _workshops.where((w) {
      final matchesSearch = _workshopSearch.isEmpty ||
          w.name.toLowerCase().contains(_workshopSearch.toLowerCase()) ||
          w.location.toLowerCase().contains(_workshopSearch.toLowerCase());
      final matchesSvc = _selectedServiceFilter == 'All' ||
          w.services.any(
            (s) => s.toLowerCase().contains(_selectedServiceFilter.toLowerCase()),
          );
      return matchesSearch && matchesSvc;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search workshops by name or area...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _workshopSearch = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            children: const [
              'All',
              'Oil Change',
              'Brake Service',
              'AC Service',
              'Engine Repair',
              'Electrical Repair',
            ]
                .map(
                  (svc) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(svc, style: const TextStyle(fontSize: 12)),
                      selected: _selectedServiceFilter == svc,
                      selectedColor: AppTheme.lightBlue,
                      onSelected: (_) =>
                          setState(() => _selectedServiceFilter = svc),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadAll,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final w = filtered[idx];
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      w.name,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    w.verified
                                        ? Icons.verified_rounded
                                        : Icons.pending_actions_rounded,
                                    size: 18,
                                    color: w.verified
                                        ? AppTheme.primaryBlue
                                        : Colors.orange,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  color: Colors.amber,
                                  size: 18,
                                ),
                                Text(
                                  w.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${w.location} • ${w.openHours}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blueGrey,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: w.services
                              .map(
                                (s) => Chip(
                                  label: Text(
                                    s,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  backgroundColor: AppTheme.lightBlue,
                                  side: BorderSide.none,
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (adminApprovalMode)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  backgroundColor: w.verified
                                      ? Colors.orange
                                      : Colors.green,
                                ),
                                onPressed: () async {
                                  await widget.api.setWorkshopVerified(
                                    w.id,
                                    !w.verified,
                                  );
                                  await _loadAll();
                                },
                                icon: Icon(
                                  w.verified
                                      ? Icons.unpublished_outlined
                                      : Icons.check_circle_outline,
                                  size: 18,
                                ),
                                label: Text(
                                  w.verified ? 'Revoke' : 'Approve Workshop',
                                ),
                              )
                            else ...[
                              TextButton.icon(
                                onPressed: () => _startChatWithWorkshop(w),
                                icon: const Icon(Icons.chat_outlined, size: 18),
                                label: const Text('Chat'),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                ),
                                onPressed: () => _openBookService(workshop: w),
                                icon: const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 18,
                                ),
                                label: const Text('Book'),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookingsTab({
    bool onlyActive = false,
    bool onlyCompleted = false,
  }) {
    final items = _bookings.where((b) {
      if (onlyActive) {
        return b.status != 'Completed' && b.status != 'Cancelled';
      }
      if (onlyCompleted) {
        return b.status == 'Completed';
      }
      return true;
    }).toList();

    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No service jobs found for this view.',
          style: TextStyle(color: Colors.blueGrey),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: items.length,
        itemBuilder: (_, idx) {
          final b = items[idx];
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openJobTracking(b),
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
                      '${b.workshopName} • ${b.date} at ${b.timeSlot}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.blueGrey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Driver: ${b.assignedDriver}  •  Invoice: PKR ${b.estimatedCost} (${b.invoiceStatus})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Tap for live timeline, invoice & chat',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.primaryBlue,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: AppTheme.primaryBlue,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStaffTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _staff.length,
        itemBuilder: (_, idx) {
          final s = _staff[idx];
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppTheme.lightBlue,
                child: Icon(Icons.engineering_rounded, color: AppTheme.primaryBlue),
              ),
              title: Text(
                '${s.name} (${s.role})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${s.specialty}\n${s.phone}'),
              trailing: Chip(
                label: Text(s.status, style: const TextStyle(fontSize: 11)),
                backgroundColor: AppTheme.lightBlue,
                side: BorderSide.none,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUsersRbacTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _users.length,
        itemBuilder: (_, idx) {
          final u = _users[idx];
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: u.active
                    ? AppTheme.lightBlue
                    : const Color(0xFFFDECEA),
                child: Icon(
                  Icons.person_rounded,
                  color: u.active ? AppTheme.primaryBlue : Colors.red,
                ),
              ),
              title: Text(
                u.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${u.email}\nRole: ${u.role.label}'),
              trailing: u.id == widget.user.id
                  ? const Chip(label: Text('You'))
                  : Switch(
                      value: u.active,
                      onChanged: (val) async {
                        await widget.api.updateUserRole(u.id, active: val);
                        await _loadAll();
                      },
                    ),
            ),
          );
        },
      ),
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
                  fontSize: 20,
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
    } else if (status == 'In Progress' || status == 'Quality Check') {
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
