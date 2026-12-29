import 'package:flutter_test/flutter_test.dart';

/// Reveal actions that are below the fold on compact test viewports.
Future<void> tapAuthControl(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.pump();
  await tester.tap(control);
}
