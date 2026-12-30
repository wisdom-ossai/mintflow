import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mintflow_flutter/core/theme/app_theme.dart';

void main() {
  testWidgets('Mint2Save theme smoke — MaterialApp builds', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: MintflowTheme.light,
        home: const Scaffold(
          body: Center(child: Text('Mint2Save')),
        ),
      ),
    );
    expect(find.text('Mint2Save'), findsOneWidget);
  });
}
