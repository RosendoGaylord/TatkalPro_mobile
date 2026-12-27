import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatkalpro_recovery/gecko_surface.dart';

Widget _host(int sid, bool ready) => Directionality(
  textDirection: TextDirection.ltr,
  child: RecoveredGeckoSurface(
    sid: sid,
    nativeReady: ready,
    fallback: Text('fallback-$sid'),
  ),
);

Map<String, Object?> _decodeParams(MethodCall call) {
  final args = call.arguments as Map;
  final bytes = args['params'] as Uint8List;
  return (const StandardMessageCodec().decodeMessage(ByteData.sublistView(bytes))
          as Map)
      .cast<String, Object?>();
}

void main() {
  testWidgets(
    'P12-B5-Ext: Session replacement creates new viewId/sid and disposes only stale view',
    (t) async {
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
          if (call.method == 'create') return 0;
          if (call.method == 'resize') {
            return <String, double>{'width': 360, 'height': 640};
          }
          return null;
        });

        await t.pumpWidget(_host(1001, true));
        await t.pumpAndSettle();

        final firstCreate = calls.singleWhere((c) => c.method == 'create');
        final firstViewId = (firstCreate.arguments as Map)['id'] as int;
        expect(firstViewId, isNot(1001));
        expect(_decodeParams(firstCreate), <String, Object?>{'sid': 1001});

        // Replace session 1001 -> 1002.
        await t.pumpWidget(_host(1002, true));
        await t.pumpAndSettle();

        final creates = calls.where((c) => c.method == 'create').toList();
        expect(creates, hasLength(2));
        final secondViewId = (creates[1].arguments as Map)['id'] as int;
        expect(secondViewId, isNot(firstViewId));
        expect(secondViewId, isNot(1002));
        expect(_decodeParams(creates[1]), <String, Object?>{'sid': 1002});

        final disposesAfterReplace = calls
            .where((c) => c.method == 'dispose')
            .toList();
        expect(disposesAfterReplace, hasLength(1));
        expect((disposesAfterReplace.single.arguments as Map)['id'], firstViewId);
        // Replacement view must NOT have been disposed.
        expect(
          disposesAfterReplace.where(
            (c) => (c.arguments as Map)['id'] == secondViewId,
          ),
          isEmpty,
        );

        // Switching to nativeReady: false falls back cleanly and disposes replacement view once.
        await t.pumpWidget(_host(1002, false));
        await t.pumpAndSettle();
        expect(find.text('fallback-1002'), findsOneWidget);
        expect(
          calls.where(
            (c) =>
                c.method == 'dispose' &&
                (c.arguments as Map)['id'] == secondViewId,
          ),
          hasLength(1),
        );
      } finally {
        messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
        debugDefaultTargetPlatformOverride = old;
      }
    },
  );
}
