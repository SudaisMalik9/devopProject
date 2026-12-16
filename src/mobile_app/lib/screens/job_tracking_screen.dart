import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'chat_hub_screen.dart';

class JobTrackingScreen extends StatefulWidget {
  final ServiceBooking booking;
  final AppUser user;
  final SmartAutoCareApi api;
  final List<StaffMember> staff;

  const JobTrackingScreen({
    super.key,
    required this.booking,
    required this.user,
    required this.api,
    this.staff = const [],
  });

  @override
  State<JobTrackingScreen> createState() => _JobTrackingScreenState();
}

class _JobTrackingScreenState extends State<JobTrackingScreen> {
  late ServiceBooking _booking;
  bool _busy = false;

  static const List<String> _stages = [
    'Pending',
    'Confirmed',
    'Driver Assigned',
    'Picked Up',
    'In Progress',
    'Quality Check',
    'Completed',
  ];

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  int get _currentStageIndex {
    final idx = _stages.indexOf(_booking.status);
    return idx < 0 ? 0 : idx;
  }

  Future<void> _updateStatus(
    String nextStatus, {
    String? driver,
    String? mechanic,
    int? pickupMileage,
    String? inspectionNotes,
    int? estimatedCost,
    String? note,
  }) async {
    setState(() => _busy = true);
    try {
      final updated = await widget.api.updateBookingStatus(
        _booking.id,
        status: nextStatus,
        assignedDriver: driver,
        assignedMechanic: mechanic,
        pickupMileage: pickupMileage,
        inspectionNotes: inspectionNotes,
        estimatedCost: estimatedCost,
        note: note,
      );
      if (!mounted) return;
      setState(() => _booking = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Status updated to $nextStatus')),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _payInvoice() async {
    setState(() => _busy = true);
    try {
      final updated = await widget.api.payBookingInvoice(_booking.id);
      if (!mounted) return;
      setState(() => _booking = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice paid successfully!')),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openBookingChat() async {
    try {
      final thread = await widget.api.startChatThread(
        workshopId: _booking.workshopId,
        workshopName: _booking.workshopName,
        bookingId: _booking.id,
        subject: '${_booking.vehicleLabel} — ${_booking.serviceType}',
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

  Future<void> _showDriverPickupDialog() async {
    final mileageController = TextEditingController(
      text: (_booking.pickupMileage ?? 38500).toString(),
    );
    final km = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Vehicle Pickup'),
        content: TextField(
          controller: mileageController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Odometer Reading at Pickup (km)',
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
                Navigator.pop(ctx, int.tryParse(mileageController.text.trim())),
            child: const Text('Mark Picked Up'),
          ),
        ],
      ),
    );
    if (km != null) {
      await _updateStatus(
        'Picked Up',
        pickupMileage: km,
        note: 'Vehicle picked up by ${widget.user.name} at $km km',
      );
    }
  }

  Future<void> _showInspectionInvoiceDialog() async {
    final notesController = TextEditingController(text: _booking.inspectionNotes);
    final costController = TextEditingController(
      text: _booking.estimatedCost.toString(),
    );
    final driverOptions = widget.staff
        .where((s) => s.role.toLowerCase().contains('driver'))
        .map((s) => s.name)
        .toList();
    if (!driverOptions.contains('Bilal Ahmed')) driverOptions.add('Bilal Ahmed');
    if (!driverOptions.contains('Hamza Khan')) driverOptions.add('Hamza Khan');

    String selectedDriver = driverOptions.contains(_booking.assignedDriver)
        ? _booking.assignedDriver
        : driverOptions.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Workshop Inspection & Assignment'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: selectedDriver,
                decoration: const InputDecoration(labelText: 'Assigned Driver'),
                items: driverOptions
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) => selectedDriver = v ?? selectedDriver,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: costController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Total Invoice Amount (PKR)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Mechanic Inspection Notes',
                ),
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
            child: const Text('Save Details'),
          ),
        ],
      ),
    );

    if (saved == true) {
      await _updateStatus(
        _booking.status == 'Pending' ? 'Confirmed' : _booking.status,
        driver: selectedDriver,
        estimatedCost: int.tryParse(costController.text.trim()) ?? _booking.estimatedCost,
        inspectionNotes: notesController.text.trim(),
        note: 'Inspection & assignment updated by workshop',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.user.role;
    final canManageWorkshop =
        role == UserRole.workshop || role == UserRole.admin;
    final isDriver = role == UserRole.driver;
    final isOwner = role == UserRole.owner;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Job & Service Tracking'),
        actions: [
          IconButton(
            tooltip: 'Chat about this booking',
            onPressed: _openBookingChat,
            icon: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: AppTheme.primaryBlue,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Top Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.navy, AppTheme.primaryBlue],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _booking.serviceType,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x33FFFFFF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _booking.status,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  _booking.vehicleLabel,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_booking.workshopName} • ${_booking.date} at ${_booking.timeSlot}',
                  style: const TextStyle(color: Color(0xFFD6E8FF), fontSize: 12),
                ),
                const SizedBox(height: 10),
                Text(
                  'Pickup: ${_booking.pickupLocation}\nDriver: ${_booking.assignedDriver}  •  Mechanic: ${_booking.assignedMechanic}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Progress Stepper Bar
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Repair Lifecycle Progress',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(_stages.length, (idx) {
                    final done = idx <= _currentStageIndex &&
                        _booking.status != 'Cancelled';
                    final isCurrent = idx == _currentStageIndex;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Icon(
                            done
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 20,
                            color: done ? AppTheme.primaryBlue : Colors.grey,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _stages[idx],
                            style: TextStyle(
                              fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: done ? AppTheme.navy : Colors.blueGrey,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Inspection Notes & Itemized Invoice
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Digital Invoice & Inspection',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppTheme.navy,
                          ),
                        ),
                      ),
                      Chip(
                        label: Text(_booking.invoiceStatus),
                        backgroundColor: _booking.invoiceStatus == 'Paid'
                            ? const Color(0xFFE6F4EA)
                            : AppTheme.lightBlue,
                      ),
                    ],
                  ),
                  if (_booking.inspectionNotes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Notes: ${_booking.inspectionNotes}',
                      style: const TextStyle(fontSize: 13, color: Colors.blueGrey),
                    ),
                  ],
                  const Divider(height: 20),
                  if (_booking.invoiceItems.isEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_booking.serviceType),
                        Text('PKR ${_booking.estimatedCost}'),
                      ],
                    )
                  else
                    ..._booking.invoiceItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(item.description)),
                            Text(
                              'PKR ${item.cost}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Amount',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: AppTheme.navy,
                        ),
                      ),
                      Text(
                        'PKR ${_booking.estimatedCost}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Role-Based Action Controls
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Actions (${role.label})',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppTheme.navy,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _openBookingChat,
                    icon: const Icon(Icons.chat_rounded),
                    label: Text(
                      isOwner
                          ? 'Chat with ${_booking.workshopName}'
                          : 'Chat with ${_booking.ownerName}',
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (isOwner &&
                      _booking.invoiceStatus != 'Paid' &&
                      _booking.status == 'Completed')
                    ElevatedButton.icon(
                      onPressed: _busy ? null : _payInvoice,
                      icon: const Icon(Icons.payment_rounded),
                      label: Text('Pay Invoice (PKR ${_booking.estimatedCost})'),
                    ),
                  if (isOwner && _booking.status == 'Pending')
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _updateStatus('Cancelled', note: 'Cancelled by owner'),
                      icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                      label: const Text(
                        'Cancel Booking',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  if (isDriver && _booking.status != 'Completed') ...[
                    if (_booking.status == 'Confirmed' ||
                        _booking.status == 'Driver Assigned')
                      ElevatedButton.icon(
                        onPressed: _busy ? null : _showDriverPickupDialog,
                        icon: const Icon(Icons.local_shipping_rounded),
                        label: const Text('Log Odometer & Mark Picked Up'),
                      ),
                    if (_booking.status == 'Picked Up')
                      ElevatedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _updateStatus(
                                  'In Progress',
                                  note: 'Vehicle delivered safely to workshop bay',
                                ),
                        icon: const Icon(Icons.warehouse_rounded),
                        label: const Text('Deliver to Workshop'),
                      ),
                  ],
                  if (canManageWorkshop && _booking.status != 'Completed') ...[
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _showInspectionInvoiceDialog,
                      icon: const Icon(Icons.assignment_ind_rounded),
                      label: const Text('Assign Driver / Update Inspection & Cost'),
                    ),
                    const SizedBox(height: 8),
                    if (_booking.status == 'Pending')
                      ElevatedButton(
                        onPressed: _busy
                            ? null
                            : () => _updateStatus(
                                  'Confirmed',
                                  driver: 'Bilal Ahmed',
                                  note: 'Booking approved and scheduled',
                                ),
                        child: const Text('Approve Booking'),
                      ),
                    if (_booking.status == 'Confirmed' ||
                        _booking.status == 'Picked Up')
                      ElevatedButton(
                        onPressed: _busy
                            ? null
                            : () => _updateStatus(
                                  'In Progress',
                                  note: 'Repair work started by workshop mechanic',
                                ),
                        child: const Text('Start Repair Work'),
                      ),
                    if (_booking.status == 'In Progress')
                      ElevatedButton(
                        onPressed: _busy
                            ? null
                            : () => _updateStatus(
                                  'Quality Check',
                                  note: 'Repair complete; final road & safety check',
                                ),
                        child: const Text('Move to Quality Check'),
                      ),
                    if (_booking.status == 'Quality Check')
                      ElevatedButton(
                        onPressed: _busy
                            ? null
                            : () => _updateStatus(
                                  'Completed',
                                  note: 'Quality check passed; digital invoice issued',
                                ),
                        child: const Text('Complete Job & Issue Invoice'),
                      ),
                  ],
                ],
              ),
            ),
          ),

          if (_booking.timeline.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Audit Timeline',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: AppTheme.navy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._booking.timeline.reversed.map(
                      (ev) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.history_rounded,
                          color: AppTheme.primaryBlue,
                          size: 20,
                        ),
                        title: Text(
                          '${ev.status} — ${ev.updatedBy}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          ev.note,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
