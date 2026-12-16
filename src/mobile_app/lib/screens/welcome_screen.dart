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

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late final SmartAutoCareApi _api;
  late final TabController _tabController;

  HealthInfo _health = HealthInfo.offline(AppConfig.localAppVersion);
  bool _loadingHealth = true;
  bool _authLoading = false;
  bool _obscurePassword = true;

  // Login controllers
  final _loginEmailController = TextEditingController(
    text: 'owner@smartautocare.pk',
  );
  final _loginPasswordController = TextEditingController(text: 'password123');

  // Register controllers
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPhoneController = TextEditingController(text: '+92-300-');
  final _regPasswordController = TextEditingController();
  final _regWorkshopNameController = TextEditingController();
  final _regWorkshopLocationController = TextEditingController();
  UserRole _regRole = UserRole.owner;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? SmartAutoCareApi();
    _tabController = TabController(length: 2, vsync: this);
    _checkBackendHealth();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regPhoneController.dispose();
    _regPasswordController.dispose();
    _regWorkshopNameController.dispose();
    _regWorkshopLocationController.dispose();
    super.dispose();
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
            hintText: 'https://devopproject-b48w4eqt.back4.app',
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

  Future<void> _signIn({String? email, String? password}) async {
    final useEmail = email ?? _loginEmailController.text.trim();
    final usePass = password ?? _loginPasswordController.text;
    if (useEmail.isEmpty || usePass.isEmpty) {
      _showSnack('Please enter both email and password.');
      return;
    }

    setState(() => _authLoading = true);
    try {
      final user = await _api.login(useEmail, usePass);
      if (!mounted) return;
      _openPortal(user);
    } catch (err) {
      if (!mounted) return;
      _showSnack(err.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  Future<void> _register() async {
    if (_regNameController.text.trim().isEmpty ||
        _regEmailController.text.trim().isEmpty ||
        _regPasswordController.text.length < 6) {
      _showSnack('Fill name, valid email, and password (6+ chars).');
      return;
    }

    setState(() => _authLoading = true);
    try {
      final user = await _api.register(
        name: _regNameController.text.trim(),
        email: _regEmailController.text.trim(),
        password: _regPasswordController.text,
        phone: _regPhoneController.text.trim(),
        role: _regRole,
        workshopName: _regRole == UserRole.workshop
            ? _regWorkshopNameController.text.trim()
            : null,
        workshopLocation: _regRole == UserRole.workshop
            ? _regWorkshopLocationController.text.trim()
            : null,
      );
      if (!mounted) return;
      _openPortal(user);
    } catch (err) {
      if (!mounted) return;
      _showSnack(err.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _authLoading = false);
    }
  }

  void _openPortal(AppUser user) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => HomeShell(user: user, api: _api),
      ),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _checkBackendHealth,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Brand Header
                Row(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.navy, AppTheme.primaryBlue],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.directions_car_filled_rounded,
                        color: Colors.white,
                        size: 27,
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
                              fontSize: 20,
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

                const SizedBox(height: 14),

                // Hero Status Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.navy, AppTheme.primaryBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x29FFFFFF),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _loadingHealth
                                  ? 'CONNECTING...'
                                  : (_health.online
                                      ? 'LIVE • ${_health.database.toUpperCase()}'
                                      : 'OFFLINE'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Icon(
                            Icons.verified_user_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'RBAC Secured',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Role-Based Auto Maintenance, Live Tracking & AI Diagnostics',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Auth Card (Sign In / Register)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    children: [
                      TabBar(
                        controller: _tabController,
                        labelColor: AppTheme.primaryBlue,
                        unselectedLabelColor: Colors.blueGrey,
                        indicatorColor: AppTheme.primaryBlue,
                        tabs: const [
                          Tab(text: 'Sign In'),
                          Tab(text: 'Create Account'),
                        ],
                      ),
                      SizedBox(
                        height: 365,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildLoginForm(),
                            _buildRegisterForm(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Quick Role-Based Demo Login (JWT RBAC)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 10),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.35,
                  children: [
                    _QuickRoleButton(
                      label: 'Vehicle Owner',
                      icon: Icons.directions_car_rounded,
                      onTap: _authLoading
                          ? null
                          : () => _signIn(
                                email: 'owner@smartautocare.pk',
                                password: 'password123',
                              ),
                    ),
                    _QuickRoleButton(
                      label: 'Workshop Manager',
                      icon: Icons.build_circle_rounded,
                      onTap: _authLoading
                          ? null
                          : () => _signIn(
                                email: 'workshop@smartautocare.pk',
                                password: 'password123',
                              ),
                    ),
                    _QuickRoleButton(
                      label: 'Driver',
                      icon: Icons.local_shipping_rounded,
                      onTap: _authLoading
                          ? null
                          : () => _signIn(
                                email: 'driver@smartautocare.pk',
                                password: 'password123',
                              ),
                    ),
                    _QuickRoleButton(
                      label: 'Administrator',
                      icon: Icons.admin_panel_settings_rounded,
                      onTap: _authLoading
                          ? null
                          : () => _signIn(
                                email: 'admin@smartautocare.pk',
                                password: 'password123',
                              ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),
                const Divider(color: AppTheme.border),
                const SizedBox(height: 8),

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

  Widget _buildLoginForm() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _loginEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primaryBlue),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _loginPasswordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline, color: AppTheme.primaryBlue),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _authLoading ? null : () => _signIn(),
            icon: _authLoading
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.login_rounded),
            label: Text(_authLoading ? 'Authenticating...' : 'Sign In'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Demo password for all 4 roles: password123\nOr tap a Quick Role button below.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Colors.blueGrey),
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<UserRole>(
            initialValue: _regRole,
            decoration: const InputDecoration(
              labelText: 'Account Role',
              prefixIcon: Icon(Icons.badge_outlined, color: AppTheme.primaryBlue),
            ),
            items: const [UserRole.owner, UserRole.workshop, UserRole.driver]
                .map(
                  (r) => DropdownMenuItem(value: r, child: Text(r.label)),
                )
                .toList(),
            onChanged: (r) => setState(() => _regRole = r ?? UserRole.owner),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _regNameController,
            decoration: const InputDecoration(
              labelText: 'Full Name',
              prefixIcon: Icon(Icons.person_outline, color: AppTheme.primaryBlue),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Address',
              prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primaryBlue),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _regPhoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: Icon(Icons.phone_outlined, color: AppTheme.primaryBlue),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _regPasswordController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Password (min 6 chars)',
              prefixIcon: Icon(Icons.lock_outline, color: AppTheme.primaryBlue),
            ),
          ),
          if (_regRole == UserRole.workshop) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _regWorkshopNameController,
              decoration: const InputDecoration(
                labelText: 'Workshop Name',
                prefixIcon: Icon(Icons.storefront_outlined, color: AppTheme.primaryBlue),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _regWorkshopLocationController,
              decoration: const InputDecoration(
                labelText: 'Workshop Address / Area',
                prefixIcon: Icon(Icons.location_on_outlined, color: AppTheme.primaryBlue),
              ),
            ),
          ],
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _authLoading ? null : _register,
            icon: const Icon(Icons.person_add_alt_1_rounded),
            label: Text(_authLoading ? 'Creating Account...' : 'Create Account'),
          ),
        ],
      ),
    );
  }
}

class _QuickRoleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  const _QuickRoleButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: AppTheme.lightBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppTheme.primaryBlue, size: 19),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
