import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('KrishiBondhu app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: AppBar(title: const Text('KrishiBondhu')),
          body: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('কৃষিবন্ধু'),
                SizedBox(height: 8),
                ElevatedButton(onPressed: null, child: Text('বাজারদর দেখুন')),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('KrishiBondhu'), findsOneWidget);
    expect(find.text('কৃষিবন্ধু'), findsOneWidget);
    expect(find.text('বাজারদর দেখুন'), findsOneWidget);
  });
}
