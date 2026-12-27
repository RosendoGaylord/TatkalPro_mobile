import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Requires an already registered native factory and a separately owned session.
// Surface initialization is a compatibility choice. No live URL or session creation.
class RecoveredGeckoSurface extends StatelessWidget {
  const RecoveredGeckoSurface({
    super.key,
    required this.sid,
    required this.nativeReady,
    required this.fallback,
  });
  static const viewType = 'tatkalpro/geckoview';
  final int sid;
  final bool nativeReady;
  final Widget fallback;
  @override
  Widget build(BuildContext context) {
    if (!nativeReady ||
        kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android)
      return fallback;
    final direction = Directionality.of(context);
    return PlatformViewLink(
      key: ValueKey<int>(sid),
      viewType: viewType,
      surfaceFactory: (_, controller) => AndroidViewSurface(
        controller: controller as AndroidViewController,
        gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{},
        hitTestBehavior: PlatformViewHitTestBehavior.opaque,
      ),
      onCreatePlatformView: (params) {
        final controller = PlatformViewsService.initSurfaceAndroidView(
          id: params.id,
          viewType: viewType,
          layoutDirection: direction,
          creationParams: <String, int>{'sid': sid},
          creationParamsCodec: const StandardMessageCodec(),
          onFocus: () => params.onFocusChanged(true),
        );
        controller.addOnPlatformViewCreatedListener(
          params.onPlatformViewCreated,
        );
        controller.create();
        return controller;
      },
    );
  }
}
