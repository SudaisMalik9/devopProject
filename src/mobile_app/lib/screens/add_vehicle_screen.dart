import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AddVehicleScreen extends StatefulWidget {
  final SmartAutoCareApi api;

  const AddVehicleScreen({super.key, required this.api});

  @override
  State<AddVehicleScreen> createState() => _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _registrationController = TextEditingController();
  final _makeController = TextEditingController();
  final _modelController = TextEditingController();
  final _mileageController = TextEditingController();
  final _colorController = TextEditingController(text: 'White');
  final _ownerController = TextEditingController(text: 'Sudais Malik');

  int _selectedYear = DateTime.now().year;
  String _vehicleType = 'Car';
  String _fuelType = 'Petrol';
  String _transmission = 'Automatic';
  bool _submitting = false;

  late final List<int> _years = List.generate(
    30,
    (idx) => DateTime.now().year + 1 - idx,
  );

  @override
  void dispose() {
    _registrationController.dispose();
    _makeController.dispose();
    _modelController.dispose();
    _mileageController.dispose();
    _colorController.dispose();
    _ownerController.dispose();
    super.dispose();
  }

  Future<void> _saveVehicle() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      await widget.api.createVehicle({
        'registrationNumber': _registrationController.text.trim().toUpperCase(),
        'make': _makeController.text.trim(),
        'model': _modelController.text.trim(),
        'year': _selectedYear,
        'type': _vehicleType,
        'fuelType': _fuelType,
        'transmission': _transmission,
        'mileage': int.parse(_mileageController.text.trim()),
        'color': _colorController.text.trim(),
        'ownerName': _ownerController.text.trim(),
      });

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save vehicle: $err')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register Vehicle')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _registrationController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Registration Number',
                    hintText: 'e.g. RWP-2026',
                    prefixIcon: Icon(Icons.pin_rounded, color: AppTheme.primaryBlue),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _makeController,
                  decoration: const InputDecoration(
                    labelText: 'Make',
                    hintText: 'e.g. Honda, Toyota, Suzuki',
                    prefixIcon: Icon(Icons.directions_car_rounded, color: AppTheme.primaryBlue),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _modelController,
                  decoration: const InputDecoration(
                    labelText: 'Model',
                    hintText: 'e.g. Civic, Corolla',
                    prefixIcon: Icon(Icons.car_rental_rounded, color: AppTheme.primaryBlue),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  initialValue: _selectedYear,
                  decoration: const InputDecoration(
                    labelText: 'Manufacturing Year',
                    prefixIcon: Icon(Icons.calendar_today_rounded, color: AppTheme.primaryBlue),
                  ),
                  items: _years
                      .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedYear = v ?? _selectedYear),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _vehicleType,
                        decoration: const InputDecoration(labelText: 'Type'),
                        items: const ['Car', 'SUV', 'Bike', 'Truck']
                            .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                            .toList(),
                        onChanged: (v) => setState(() => _vehicleType = v ?? 'Car'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _fuelType,
                        decoration: const InputDecoration(labelText: 'Fuel'),
                        items: const ['Petrol', 'Diesel', 'Hybrid', 'Electric']
                            .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                            .toList(),
                        onChanged: (v) => setState(() => _fuelType = v ?? 'Petrol'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _transmission,
                  decoration: const InputDecoration(labelText: 'Transmission'),
                  items: const ['Automatic', 'Manual']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _transmission = v ?? 'Automatic'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _mileageController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Current Mileage (km)',
                    hintText: 'e.g. 32000',
                    prefixIcon: Icon(Icons.speed_rounded, color: AppTheme.primaryBlue),
                  ),
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed < 0) {
                      return 'Enter valid non-negative mileage';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _colorController,
                  decoration: const InputDecoration(
                    labelText: 'Color',
                    prefixIcon: Icon(Icons.color_lens_rounded, color: AppTheme.primaryBlue),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _ownerController,
                  decoration: const InputDecoration(
                    labelText: 'Owner Name',
                    prefixIcon: Icon(Icons.person_rounded, color: AppTheme.primaryBlue),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _saveVehicle,
                  icon: _submitting
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(_submitting ? 'Saving to Firebase...' : 'Save Vehicle'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
