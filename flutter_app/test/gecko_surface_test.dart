import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/gecko_surface.dart';

Widget host(int sid, bool ready) => Directionality(
  textDirection: TextDirection.ltr,
  child: RecoveredGeckoSurface(
    sid: sid,
    nativeReady: ready,
    fallback: const Text('offline'),
  ),
);
void main() {
  testWidgets('B5 no factory keeps fallback', (t) async {
    await t.pumpWidget(host(71, false));
    expect(find.text('offline'), findsOneWidget);
    expect(find.byType(PlatformViewLink), findsNothing);
  });
  testWidgets('B5 non Android never opens native view', (t) async {
    final old = debugDefaultTargetPlatformOverride;
    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await t.pumpWidget(host(72, true));
      expect(find.text('offline'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = old;
    }
  });
  testWidgets('B5 Android platform channel carries sid and disposes view', (
    t,
  ) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final old = debugDefaultTargetPlatformOverride;
    try {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, (
        call,
      ) async {
        calls.add(call);
        if (call.method == 'create') return 23;
        if (call.method == 'resize')
          return <String, double>{'width': 800, 'height': 600};
        return null;
      });
      await t.pumpWidget(host(912345, true));
      await t.pumpAndSettle();
      final args =
          calls.singleWhere((c) => c.method == 'create').arguments as Map;
      expect(args['viewType'], 'tatkalpro/geckoview');
      expect(args['id'], isNot(912345));
      final bytes = args['params'] as Uint8List;
      expect(
        const StandardMessageCodec().decodeMessage(ByteData.sublistView(bytes)),
        {'sid': 912345},
      );
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
      expect(
        calls.where(
          (c) => c.method == 'dispose' && c.arguments['id'] == args['id'],
        ),
        hasLength(1),
      );
    } finally {
      messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
      debugDefaultTargetPlatformOverride = old;
    }
  });
}
