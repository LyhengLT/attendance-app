import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mindease_attendance/widgets/status_badge.dart';
import 'package:mindease_attendance/providers/attendance_provider.dart';

void main() {
  testWidgets('StatusBadge renders the late label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatusBadge(
                label: 'Late', color: Colors.amber, bg: Color(0x33FFC107), icon: Icons.timelapse),
          ),
        ),
      ),
    );
    expect(find.text('Late'), findsOneWidget);
  });

  test('late threshold: before 09:00 is on_time, after is late', () {
    expect(AttendanceController.statusForNow(DateTime(2026, 1, 1, 8, 59)), 'on_time');
    expect(AttendanceController.statusForNow(DateTime(2026, 1, 1, 9, 1)), 'late');
  });
}
