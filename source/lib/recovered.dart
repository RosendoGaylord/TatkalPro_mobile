// Reconstructed from TatkalPro 1.0.25 ARM64. Names and type annotations
// are editorial. The original compiled image remains the reference.
import 'constants.dart';

String _s(int index) => strings[index]!;
String _lookup(int index, String key, String otherwise) {
  for (final pair in maps[index]!) {
    if (pair.first == key) return pair.last as String;
  }
  return otherwise;
}

// Each region uses the map at the given pool index, then handles a null
// result. The defaults differ between display and selection paths.
String providerLabel(String key) => _lookup(14926, key, _s(31)); // R06817
String quotaText(String key) => _lookup(11005, key, key); // R06818
String mealChoice(String key) => _lookup(14923, key, _s(1872)); // R06824
String berthChoice(String key) => _lookup(14924, key, _s(14925)); // R06825
String berthLongName(String key) => _lookup(14799, key, _s(14800)); // R06849
String berthLabel(String key) => _lookup(12913, key, key); // R07069
String genderLabel(String key) => _lookup(12915, key, key); // R07072
String quotaLabel(String key) => _lookup(11317, key, key); // R07095

// R06826 and R06807
String genderChoice(String code) => code == _s(1864)
    ? _s(14789)
    : code == _s(14790)
    ? _s(14791)
    : _s(14792);
String methodGroup(String code) {
  if (code == _s(1809) || code == _s(12704)) return _s(14768);
  if (code == _s(14769) || code == _s(14770)) return _s(14771);
  return _s(9725);
}

// R06762 through R06767. Pure local input checks.
String? checkPrintedName(String input) {
  final name = input.trim();
  if (name.isEmpty) return _s(11771);
  if (name.length < 2) return _s(11772);
  if (!RegExp(_s(11773)).hasMatch(name)) return _s(11774);
  return null;
}

String digits(String input) => input.replaceAll(RegExp(_s(11790)), _s(31));
String brand(String input) {
  final value = digits(input);
  if (value.isEmpty) return _s(31);
  for (final (pattern, label) in const [
    (11779, 11778),
    (11780, 11781),
    (11782, 11783),
    (11784, 11785),
    (11786, 11787),
    (11788, 11789),
  ]) {
    if (RegExp(_s(pattern)).hasMatch(value)) return _s(label);
  }
  return _s(31);
}

bool isAmex(String input) => brand(input) == _s(11778);
int requiredLength(String input) => isAmex(input) ? 4 : 3;
String? checkLength(String value, String prefix) {
  final count = digits(value).length;
  final expected = requiredLength(prefix);
  if (count == 0) return _s(11775);
  if (count != expected || count != value.trim().length) {
    return _s(11776) + expected.toString() + _s(11777);
  }
  return null;
}

// R16786 and R16785. Asset loading is passed in for offline testing.
// The two fields match offsets 0x7 and 0xb in the compressed object.
typedef Entry = ({String code, String name});
typedef Loader = Future<String> Function(String path);
Future<List<Entry>> loadRows(Loader load, String path) async {
  final entries = <Entry>[];
  final data = await load(path);
  for (final raw in data.split(_s(1149))) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final split = line.indexOf(_s(1528));
    if (split < 0) continue;
    final code = line.substring(0, split).trim();
    final name = line.substring(split + 1).trim();
    if (code.isNotEmpty) entries.add((code: code, name: name));
  }
  return entries;
}

class StationCache {
  List<Entry>? _rows;
  Future<void> loadStations(Loader load) async {
    if (_rows != null) return;
    _rows = await loadRows(load, _s(11007));
  }

  List<Entry>? get entries => _rows;
}

// R17509. The two callbacks stand in for the async preference operations.
// The memory write precedes persistence. The error path returns normally.
class BrowserPreference {
  bool? gecko;
  Future<void> save(
    bool value,
    Future<Future<bool> Function(String, String)> Function() preferences,
  ) async {
    gecko = value;
    try {
      final write = await preferences();
      await write(_s(1766), value ? _s(1767) : _s(1768));
    } catch (_) {
      return;
    }
  }
}

// R06769. Filtering empty pieces is inferred from the closure on the split.
String normalizeExpiry(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  final parts = value
      .split(RegExp(_s(11796)))
      .where((s) => s.isNotEmpty)
      .toList();
  String month, year;
  if (parts.length >= 2) {
    month = parts.first;
    year = parts[1];
  } else {
    final d = digits(value);
    if (![3, 4, 6].contains(d.length)) return '';
    final split = d.length == 3 ? 1 : 2;
    month = d.substring(0, split);
    year = d.substring(split);
  }
  if (month.length == 1) month = _s(3259) + month;
  if (year.length == 4) year = year.substring(2);
  if (month.length != 2 || year.length != 2) return '';
  return month + _s(485) + year;
}

// R06768. The device date is supplied to make the boundaries testable.
String? checkExpiry(String raw, DateTime now) {
  if (raw.trim().isEmpty) return _s(11791);
  final date = normalizeExpiry(raw);
  if (date.isEmpty) return _s(11792);
  final month = int.parse(date.substring(0, 2));
  final year = 2000 + int.parse(date.substring(3));
  if (month < 1 || month > 12) return _s(11793);
  if (year < now.year || year == now.year && month < now.month)
    return _s(11794);
  if (year > now.year + 20) return _s(11795);
  return null;
}

// R06771, R06772 and R06770. Offline text field validation.
bool checkDigitSum(String raw) {
  final d = digits(raw);
  if (d.isEmpty) return false;
  int total = 0;
  bool twice = false;
  for (int i = d.length - 1; i >= 0; i--) {
    int n = d.codeUnitAt(i) - 48;
    if (twice) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    total += n;
    twice = !twice;
  }
  return total % 10 == 0;
}

List<int> acceptedLengths(String raw) {
  final label = brand(raw);
  if (label == _s(11778)) return [15];
  if (label == _s(11787)) return [14];
  if (label == _s(11789)) return [16, 19];
  return [16];
}

String? checkNumber(String raw) {
  final d = digits(raw);
  if (d.isEmpty) return _s(11798);
  final lengths = acceptedLengths(d);
  if (!lengths.contains(d.length)) {
    final b = brand(d);
    return (b.isEmpty ? _s(11799) : b) +
        _s(11800) +
        lengths.join(_s(9000)) +
        _s(11801) +
        d.length.toString() +
        _s(1231);
  }
  if (!checkDigitSum(d)) return _s(11802);
  return null;
}

// R06823 and R06848. Original field order and raw string concatenation.
// These functions only return text. They do not evaluate or send it.
typedef Passenger = ({
  String name,
  int age,
  String gender,
  String berth,
  String meal,
});
String passengerText(Passenger p) => [
  _s(14793),
  p.name,
  _s(14794),
  p.age,
  _s(14795),
  genderChoice(p.gender),
  _s(14796),
  berthChoice(p.berth),
  _s(14797),
  mealChoice(p.meal),
  _s(14922),
  p.meal,
  _s(14798),
].join();
String passengerLongText(Passenger p) => [
  _s(14793),
  p.name,
  _s(14794),
  p.age,
  _s(14795),
  genderChoice(p.gender),
  _s(14796),
  berthLongName(p.berth),
  _s(14797),
  p.meal,
  _s(14798),
].join();

// R17356. Cached train list with stored additions. Dynamic List.insert
// and duplicate handling are inferred from the index and set operations.
class TrainCache {
  List<Entry>? entries;
  Future<void> loadTrains(
    Loader load,
    Future<List<String>?> Function(String) read,
  ) async {
    if (entries != null) return;
    final rows = await loadRows(load, _s(11681));
    final additions = await read(_s(11682)) ?? const [];
    final codes = rows.map((r) => r.code).toSet();
    for (final item in additions) {
      final cut = item.indexOf(_s(1528));
      if (cut <= 0) continue;
      final code = item.substring(0, cut);
      if (codes.contains(code)) continue;
      rows.insert(0, (code: code, name: item.substring(cut + 1)));
    }
    entries = rows;
  }
}
