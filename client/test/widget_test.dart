import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ultimate_xo/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen shows title and Quick Match', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    expect(find.text('ULTIMATE X·O'), findsOneWidget);
    expect(find.text('Quick Match'), findsOneWidget);
  });
}
