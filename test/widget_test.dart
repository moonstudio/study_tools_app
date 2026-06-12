import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_tools_app/app/study_tools_app.dart';
import 'package:study_tools_app/home/home_page.dart';

void main() {
  testWidgets('boots app to home page', (tester) async {
    await tester.pumpWidget(const StudyToolsApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
  });
}
