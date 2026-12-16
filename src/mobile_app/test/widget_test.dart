import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_auto_care_mobile/config/app_config.dart';
import 'package:smart_auto_care_mobile/main.dart';
import 'package:smart_auto_care_mobile/models/models.dart';

void main() {
  test('Vehicle model parses JSON and builds display label', () {
    final vehicle = Vehicle.fromJson({
      'id': 'veh-1001',
      'registrationNumber': 'ABC-123',
      'make': 'Honda',
      'model': 'Civic',
      'year': 2022,
      'mileage': 38400,
    });

    expect(vehicle.displayLabel, 'Honda Civic - ABC-123');
    expect(vehicle.nextServiceMileage, 43400);
  });

  testWidgets('WelcomeScreen renders branding, roles, and version footer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartAutoCareApp());

    expect(find.text('Smart Auto Care'), findsOneWidget);
    expect(find.text('Vehicle Owner'), findsOneWidget);
    expect(find.text('Workshop Manager'), findsOneWidget);
    expect(find.text('Driver'), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget);
    expect(find.byKey(const Key('app_version_footer')), findsOneWidget);
    expect(find.text(AppConfig.localAppVersion), findsOneWidget);
  });
}
