import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:runner_lab/main.dart';

void main() {
  for (final mode in ['success', 'pending']) {
    testWidgets('Local fixture $mode with synthetic browser events', (
      tester,
    ) async {
      const ch = MethodChannel('recovery/runner14');
      final messenger = tester.binding.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(ch, (call) async {
        calls.add(call.method);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(ch, null));
      await tester.pumpWidget(const MaterialApp(home: RunnerLab()));
      await tester.pumpAndSettle();
      Future<void> event(int sid) async {
        await messenger.handlePlatformMessage(
          ch.name,
          ch.codec.encodeMethodCall(
            MethodCall('pageFinished', {'sid': sid, 'url': 'paymentoptions'}),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      await event(999);
      expect(find.text('Sample success'), findsNothing);
      await event(14);
      expect(find.textContaining('stage 5'), findsOneWidget);
      await tester.tap(find.text('Sample failure'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Payment failed'), findsOneWidget);
      await tester.tap(find.text('Sample $mode'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          mode == 'success'
              ? 'SUCCESS · stage 6 · stopped'
              : 'PAYMENT_PENDING · stage 5 · stopped',
        ),
        findsOneWidget,
      );
      expect(find.text('Sample success'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(calls, ['create', 'dispose']);
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }
}
