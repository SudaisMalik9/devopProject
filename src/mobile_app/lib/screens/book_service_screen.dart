import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class BookServiceScreen extends StatefulWidget {
  final SmartAutoCareApi api;
  final List<Vehicle> vehicles;
  final List<Workshop> workshops;
  final Workshop? initialWorkshop;
  final String? initialService;

  const BookServiceScreen({
    super.key,
    required this.api,
    required this.vehicles,
    required this.workshops,
    this.initialWorkshop,
    this.initialService,
  });

  @override
  State<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends State<BookServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _remarksController = TextEditingController();
  final _pickupController = TextEditingController(
    text: 'Satellite Town, Rawalpindi',
  );

  Workshop? _selectedWorkshop;
  Vehicle? _selectedVehicle;
  String _selectedService = 'General Service';
  String _selectedTime = '10:00 AM';
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  bool _submitting = false;

  static const List<String> _services = [
    'General Service',
    'Oil Change',
    'Engine Repair',
    'Brake Service',
    'AC Service',
    'Electrical Repair',
    'Tyre Service',
    'Car Wash',
  ];

  static const List<String> _timeSlots = [
    '09:00 AM',
    '10:00 AM',
    '11:00 AM',
    '12:00 PM',
    '02:00 PM',
    '03:00 PM',
    '04:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    _selectedWorkshop = widget.initialWorkshop ??
        (widget.workshops.isNotEmpty ? widget.workshops.first : null);
    _selectedVehicle =
        widget.vehicles.isNotEmpty ? widget.vehicles.first : null;
    if (widget.initialService != null &&
        _services.contains(widget.initialService)) {
      _selectedService = widget.initialService!;
    }
  }

  @override
  void dispose() {
    _remarksController.dispose();
    _pickupController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submitBooking() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedWorkshop == null || _selectedVehicle == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please ensure a vehicle and workshop are selected.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final dateStr =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

      await widget.api.createBooking({
        'vehicleId': _selectedVehicle!.id,
        'vehicleLabel': _selectedVehicle!.displayLabel,
        'ownerName': _selectedVehicle!.ownerName,
        'workshopId': _selectedWorkshop!.id,
        'workshopName': _selectedWorkshop!.name,
        'workshopLocation': _selectedWorkshop!.location,
        'serviceType': _selectedService,
        'date': dateStr,
        'timeSlot': _selectedTime,
        'pickupLocation': _pickupController.text.trim(),
        'remarks': _remarksController.text.trim(),
      });

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booking failed: $err')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate =
        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}';

    return Scaffold(
      appBar: AppBar(title: const Text('Book Service Appointment')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<Workshop>(
                  initialValue: _selectedWorkshop,
                  decoration: const InputDecoration(
                    labelText: 'Workshop',
                    prefixIcon: Icon(
                      Icons.car_repair_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  items: widget.workshops
                      .map(
                        (w) => DropdownMenuItem(
                          value: w,
                          child: Text(
                            '${w.name} (${w.location})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (w) => setState(() => _selectedWorkshop = w),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<Vehicle>(
                  initialValue: _selectedVehicle,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle',
                    prefixIcon: Icon(
                      Icons.directions_car_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  items: widget.vehicles
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text(v.displayLabel),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _selectedVehicle = v),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedService,
                  decoration: const InputDecoration(
                    labelText: 'Service Type',
                    prefixIcon: Icon(
                      Icons.build_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  items: _services
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (s) =>
                      setState(() => _selectedService = s ?? _selectedService),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(13),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Preferred Date',
                      prefixIcon: Icon(
                        Icons.calendar_month_rounded,
                        color: AppTheme.primaryBlue,
                      ),
                    ),
                    child: Text(formattedDate),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Select Time Slot',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _timeSlots.map((slot) {
                    return ChoiceChip(
                      label: Text(slot),
                      selected: _selectedTime == slot,
                      selectedColor: AppTheme.lightBlue,
                      onSelected: (_) => setState(() => _selectedTime = slot),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _pickupController,
                  decoration: const InputDecoration(
                    labelText: 'Pickup / Service Address',
                    prefixIcon: Icon(
                      Icons.location_on_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _remarksController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Additional Remarks',
                    hintText: 'Describe any issue or maintenance request',
                    prefixIcon: Icon(
                      Icons.notes_rounded,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _submitting ? null : _submitBooking,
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
                  label: Text(
                    _submitting ? 'Submitting Booking...' : 'Confirm Booking',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
