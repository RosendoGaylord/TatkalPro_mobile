// v1.0.25 application-side message handling. Only synthetic replies are supplied.
// Field and class names are review aliases. There is no Android or network transport.
import 'dart:convert';
import 'dart:typed_data';

import 'rail_data.dart';

class RailFailure implements Exception {
  final String message;
  const RailFailure(this.message);
  @override
  String toString() => message;
}

class ReplyFault implements Exception {
  final String? message;
  const ReplyFault(this.message);
  @override
  String toString() => message ?? 'network';
}

class RecordedCall {
  final String channel, method;
  final Map<String, Object?>? arguments;
  const RecordedCall(this.channel, this.method, this.arguments);
  List<Object?> toJson() => [channel, method, arguments];
}

// No platform plugin is loaded. Synchronous replays preserve payloads and return
// values without modeling Flutter event-loop timing.
class PlatformReplay {
  static const rail = 'tatkalpro/rail';
  static const native = 'tatkalpro/native_tap';
  static const device = 'tatkalpro/device';
  final Object? reply;
  final ReplyFault? fault;
  final calls = <RecordedCall>[];

  PlatformReplay({this.reply, this.fault});

  T? _call<T>(String channel, String method, [Map<String, Object?>? args]) {
    calls.add(RecordedCall(channel, method, args));
    if (fault != null) throw fault!;
    return reply as T?;
  }

  // R07761. This closure appends the original key and an encoded value.
  static String appendField(String query, String key, String value) =>
      '$query&$key=${Uri.encodeQueryComponent(value)}';

  // R17069
  Object? ntes(String operation, Map<String, String> fields) {
    var query = 'service=TrainRunningMob&subService=$operation';
    fields.forEach((key, value) {
      query = appendField(query, key, value);
    });
    final raw = _call<String>(rail, 'ntes', {'q': query});
    if (raw == null || raw.trim().isEmpty) {
      throw const RailFailure('No reply from NTES. Please try again.');
    }
    try {
      return jsonDecode(raw);
    } on FormatException {
      throw const RailFailure(
        'NTES sent an unreadable reply. Please try again.',
      );
    }
  }

  // R17065
  TrainRun fullRun(String number, String date) {
    final row = ntes('ShowFullRunJson', {'trainNo': number, 'startDate': date});
    if (row is Map && row['STNS'] is List && (row['STNS'] as List).isNotEmpty) {
      return TrainRun.fromMap(row);
    }
    final message = row is Map ? (row['AlertMsg'] ?? '').toString().trim() : '';
    throw RailFailure(
      message.isNotEmpty
          ? message
          : 'NTES has no running details for train $number on $date.',
    );
  }

  // R17073
  List<TrainInstance> instances(String number) {
    final row = ntes('GetTrainInstance', {'trainNo': number});
    if (row is Map && row['vInstanceList'] is List) {
      return [
        for (final item in row['vInstanceList'] as List)
          if (item is Map) TrainInstance.fromMap(item),
      ];
    }
    final message = row is Map ? (row['AlertMsg'] ?? '').toString().trim() : '';
    if (message.isNotEmpty) throw RailFailure(message);
    return const [];
  }

  // R17085. Only the platform exception handler translates the transport error.
  PnrResult pnr(String number) {
    try {
      final raw = _call<String>(rail, 'pnr', {'pnr': number});
      if (raw == null || raw.trim().isEmpty) {
        throw const RailFailure(
          'No reply from the PNR enquiry. Please try again.',
        );
      }
      final row = jsonDecode(raw);
      if (row is! Map) {
        throw const RailFailure('Unreadable PNR reply. Please try again.');
      }
      final message = (row['errorMessage'] ?? '').toString().trim();
      if (message.isNotEmpty && row['passengerList'] == null) {
        throw RailFailure(message);
      }
      return PnrResult.fromMap(row);
    } on ReplyFault catch (e) {
      throw RailFailure(
        'Could not reach Indian Railways PNR enquiry (${e.message ?? "network"}). Please try again.',
      );
    }
  }

  // R16847
  String imageAction(String action, List<int> data, String name) {
    try {
      return _call<String>(native, 'imageAction', {
            'action': action,
            'bytes': Uint8List.fromList(data),
            'name': name,
          }) ??
          'error:no_result';
    } catch (e) {
      return 'error:$e';
    }
  }

  // R16848. Records a string. Nothing is launched.
  String launchIntent(String url) {
    try {
      return _call<String>(native, 'launchIntent', {'url': url}) ??
          'error:no_result';
    } catch (e) {
      return 'error:$e';
    }
  }

  // R17514. Records the path only. No file is opened or installed.
  String installationResult(String path) =>
      _call<String>(device, 'installApk', {'path': path}) ?? 'error';

  // R16594. The observed handler discards the return value.
  void paymentDone() {
    try {
      _call<Object>(native, 'paymentDone');
    } catch (_) {
      // The release returns null on the exception path.
    }
  }

  // R05807 fragment. Offsets are relative to the tagged object. The owning
  // widget, async callback and original field names are still unresolved.
  void keepScreenOn(Object? field35, bool field43) {
    _call<Object>(device, 'keepScreenOn', {'on': field35 != null || field43});
  }
}
