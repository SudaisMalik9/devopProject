import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'home_shell.dart';

class WelcomeScreen extends StatefulWidget {
  final SmartAutoCareApi? api;

  const WelcomeScreen({super.key, this.api});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final SmartAutoCareApi _api;
  HealthInfo _health = HealthInfo.offline(AppConfig.localAppVersion);
  bool _loadingHealth = true;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? SmartAutoCareApi();
    _checkBackendHealth();
  }

  Future<void> _checkBackendHealth() async {
    setState(() => _loadingHealth = true);
    final info = await _api.fetchHealth();
    if (!mounted) return;
    setState(() {
      _health = info;
      _loadingHealth = false;
    });
  }

  Future<void> _configureApiUrl() async {
    final controller = TextEditingController(text: AppConfig.apiBaseUrl);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend API Endpoint'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'API Base URL',
            hintText: 'https://your-service.onrender.com',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save & Test'),
          ),
        ],
      ),
    );

    if (updated != null && updated.isNotEmpty) {
      AppConfig.apiBaseUrl = updated;
      await _checkBackendHealth();
    }
  }

  void _enterRole(UserRole role) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => HomeShell(role: role, api: _api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _checkBackendHealth,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Header
                Row(
                  children: [
                    Container(
                      height: 50,
                      width: 50,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryBlue,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(
                        Icons.directions_car_filled_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Smart Auto Care',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.navy,
                            ),
                          ),
                          Text(
                            'Your car, our responsibility',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Configure Backend API URL',
                      onPressed: _configureApiUrl,
                      icon: const Icon(
                        Icons.settings_ethernet_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Hero Card
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.navy, AppTheme.primaryBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x29FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _loadingHealth
                              ? 'Checking live backend...'
                              : (_health.online
                                  ? 'LIVE • ${_health.database.toUpperCase()}'
                                  : 'OFFLINE DEMO MODE'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Smart Vehicle Repair & Maintenance',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Connect vehicle owners, workshops, drivers, and admins on one Firebase-backed mobile platform.',
                        style: TextStyle(
                          color: Color(0xFFE0ECFF),
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Choose Your Portal',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 12),

                ...UserRole.values.map(
                  (role) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _RoleCard(
                      role: role,
                      icon: _iconForRole(role),
                      onTap: () => _enterRole(role),
                    ),
                  ),
                ),

                const SizedBox(height: 14),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 10),

                // Mandatory Live CI/CD Version Banner (Task 2.5)
                Center(
                  child: Column(
                    children: [
                      Text(
                        _health.appVersion,
                        key: const Key('app_version_footer'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Smart Auto Care © 2026 • Firebase Cloud Firestore',
                        style: TextStyle(fontSize: 11, color: Colors.blueGrey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _iconForRole(UserRole role) {
    switch (role) {
      case UserRole.owner:
        return Icons.directions_car_rounded;
      case UserRole.workshop:
        return Icons.build_circle_rounded;
      case UserRole.driver:
        return Icons.local_shipping_rounded;
      case UserRole.admin:
        return Icons.admin_panel_settings_rounded;
    }
  }
}

class _RoleCard extends StatelessWidget {
  final UserRole role;
  final IconData icon;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppTheme.primaryBlue, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    role.label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    role.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: Colors.blueGrey,
            ),
          ],
        ),
      ),
    );
  }
}
