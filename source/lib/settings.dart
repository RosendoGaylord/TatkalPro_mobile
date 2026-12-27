// Recovered v1.0.25 local configuration codec. Use synthetic inputs for tests.
// Keep opaque string values in memory. No native storage or network adapter.
import 'dart:convert';

import 'local_models.dart' show Row, SavedPassenger, OpenValues;
import 'recovered.dart' show TrainCache;

const stationAliases = {
  'CSTM': 'CSMT',
  'ALD': 'PRYJ',
  'MGS': 'DDU',
  'HBJ': 'RKMP',
  'JHS': 'VGLJ',
};
const providerCodes = [
  'UPI',
  'PHONEPE',
  'RAZORPAY',
  'PAYTM',
  'PAYTM_UPI',
  'PAYU',
  'GOOGLEPAY',
  'AMAZONPAY',
];
const retainedProviders = ['PHONEPE', 'GOOGLEPAY'];
const upiModes = {'APP', 'QR', 'ID'};

// R06822
String stationCode(String input) {
  final code = input.trim().toUpperCase();
  return stationAliases[code] ?? code;
}

// R08771
String savedProvider(String code) =>
    providerCodes.contains(code) && !retainedProviders.contains(code)
    ? 'PHONEPE'
    : code;
// R07012
String displayGroup(String code) => providerCodes.contains(code)
    ? 'UPI'
    : code.startsWith('EWALLET_')
    ? 'TOPUP'
    : code;

// CID 302. Names with uncertain meanings retain their original short keys.
// R08770, R08772, R07026, R07027. Preserve the field order and null rules.
class AppSettings {
  String u,
      p,
      from,
      to,
      dd,
      train,
      travelClass,
      quota,
      mo,
      pm,
      cn,
      ce,
      cv,
      cna,
      ui,
      nb,
      wv,
      bv,
      um,
      mode;
  bool wf;
  int sd;
  List<SavedPassenger> passengers;
  AppSettings.fromMap(Row m)
    : u = (m['u'] ?? '') as String,
      p = (m['p'] ?? '') as String,
      from = stationCode((m['f'] ?? '') as String),
      to = stationCode((m['t'] ?? '') as String),
      dd = (m['dd'] ?? '') as String,
      train = (m['tr'] ?? '') as String,
      travelClass = (m['cl'] ?? '3A') as String,
      quota = (m['q'] ?? 'TATKAL') as String,
      mo = (m['mo'] ?? '') as String,
      pm = savedProvider((m['pm'] ?? 'CREDIT_CARD') as String),
      cn = (m['cn'] ?? '') as String,
      ce = (m['ce'] ?? '') as String,
      cv = (m['cv'] ?? '') as String,
      cna = (m['cna'] ?? '') as String,
      ui = (m['ui'] ?? '') as String,
      nb = (m['nb'] ?? '') as String,
      wv = (m['wv'] ?? 'OLD') as String,
      bv = 'IRCTC',
      wf = m['wf'] == true,
      um = upiModes.contains(m['um'])
          ? m['um'] as String
          : ((m['ui'] ?? '').toString().trim().isEmpty ? 'APP' : 'ID'),
      mode = m['md'] == 'manual' ? 'manual' : 'auto',
      sd = ((m['sd'] as num?)?.toInt() ?? 10).clamp(-60, 59),
      passengers = ((m['pax'] as List?) ?? [])
          .map((x) => SavedPassenger.fromMap(x as Row))
          .toList();
  Row toMap() => {
    'u': u,
    'p': p,
    'f': from,
    't': to,
    'dd': dd,
    'tr': train,
    'cl': travelClass,
    'q': quota,
    'mo': mo,
    'pm': pm,
    'cn': cn,
    'ce': ce,
    'cv': cv,
    'cna': cna,
    'ui': ui,
    'nb': nb,
    'wv': wv,
    'bv': bv,
    'wf': wf,
    'um': um,
    'md': mode,
    'sd': sd,
    'pax': passengers.map((x) => x.toMap()).toList(),
  };
  // R14917 and R07025
  factory AppSettings.decode(String raw) =>
      AppSettings.fromMap(jsonDecode(raw) as Row);
  String encode() => jsonEncode(toMap());
}

// R17496 and R08897. Keep the live cache and saved list distinct.
Future<void> saveExtraTrain(
  TrainCache cache,
  OpenValues open,
  String code,
  String name,
) async {
  if (code.isEmpty || name.isEmpty) return;
  try {
    final store = await open();
    final entries = store.read('extra_trains') as List<String>? ?? <String>[];
    entries.removeWhere((row) => row.startsWith('$code|'));
    entries.insert(0, '$code|$name');
    await store.write('extra_trains', entries.take(200).toList());
    final live = cache.entries;
    if (live != null) {
      live.removeWhere((row) => row.code == code);
      live.insert(0, (code: code, name: name));
    }
  } catch (_) {
    return;
  }
}

// R07063 local validation. R07064 and R07065 data mutations.
// Flutter form widgets and state notifications remain separate.
typedef PassengerErrors = ({String? name, String? age});
PassengerErrors passengerErrors(String name, String age) {
  final years = int.tryParse(age.trim()) ?? 0;
  return (
    name: name.trim().length < 2
        ? 'Enter the full name (at least 2 letters)'
        : null,
    age: years < 1 || years > 125 ? 'Enter age between 1 and 125' : null,
  );
}

extension PassengerEditing on AppSettings {
  void appendPassenger(SavedPassenger passenger) {
    if (passengers.length >= 6) return;
    passengers.add(passenger);
  }

  void replacePassenger(int index, SavedPassenger passenger) {
    passengers[index] = passenger;
  }
}

// R18493 and R16883. This store is an isolated copy for replaying transitions.
// No platform API is called. The input map remains unchanged.
class SettingsReplay {
  final Map<String, String> _copy;
  final List<String> events = [];
  AppSettings? current;
  SettingsReplay(Map<String, String> original) : _copy = Map.of(original);
  Map<String, String> get snapshot => Map.unmodifiable(_copy);

  // R14918 and R07019. Native secure storage is outside the replay.
  String? readSecure() {
    events.add('read cfg_secure');
    return _copy['cfg_secure'];
  }

  void writeSecure(String text) {
    events.add('write cfg_secure');
    _copy['cfg_secure'] = text;
  }

  void _clearLegacy() {
    events.add('remove cfg');
    _copy.remove('cfg');
  }

  void load() {
    String? text = readSecure();
    events.add('read cfg');
    final old = _copy['cfg'];
    if (text == null && old != null) {
      writeSecure(old);
      _clearLegacy();
      text = old;
    } else if (text != null && old != null) {
      _clearLegacy();
    }
    if (text != null) {
      try {
        current = AppSettings.decode(text);
      } on FormatException {
        // Retain the previous in-memory settings on malformed input.
      } on TypeError {
        // The release catches a failed decode before notifying listeners.
      }
    }
    events.add('notify');
  }

  void save() {
    final entry = current;
    if (entry == null) throw StateError('Replay has no settings to save');
    events.add('notify');
    writeSecure(entry.encode());
  }
}
