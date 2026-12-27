// Parser & filtering helpers for original APK `CODE|Name` station and
// `NUMBER|Name` train catalogs (`assets/stations.txt`, `assets/trains.txt`),
// plus `extra_trains` merge matching `R17496`/`R08897`.
// Raw APK asset files are NOT bundled in the public repository; stage them
// locally with `tool/stage_assets.py` or supply explicit test fixtures.
import 'package:flutter/services.dart' show rootBundle;

import '../screens/station_picker_screen.dart';

class TrainEntry {
  const TrainEntry({required this.number, required this.name});
  final String number;
  final String name;
}

class BundledCatalog {
  const BundledCatalog({
    required this.stations,
    required this.trains,
    required this.stationsLoadedFromAsset,
    required this.trainsLoadedFromAsset,
  });

  final List<StationEntry> stations;
  final List<TrainEntry> trains;
  final bool stationsLoadedFromAsset;
  final bool trainsLoadedFromAsset;
}

class CatalogLoader {
  CatalogLoader._();

  static const String stationsAssetPath = 'assets/stations.txt';
  static const String trainsAssetPath = 'assets/trains.txt';
  static const int maxExtraTrains = 200; // R17496 / R08897

  /// Parses pipe-delimited `CODE|Name` lines from original `stations.txt`.
  static List<StationEntry> parseStations(String raw) {
    final out = <StationEntry>[];
    for (final line in raw.split('\n')) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final idx = t.indexOf('|');
      if (idx <= 0 || idx == t.length - 1) continue;
      out.add(
        StationEntry(
          code: t.substring(0, idx).trim(),
          name: t.substring(idx + 1).trim(),
        ),
      );
    }
    return out;
  }

  /// Parses pipe-delimited `NUMBER|Name` lines from original `trains.txt`.
  static List<TrainEntry> parseTrains(String raw) {
    final out = <TrainEntry>[];
    for (final line in raw.split('\n')) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final idx = t.indexOf('|');
      if (idx <= 0 || idx == t.length - 1) continue;
      out.add(
        TrainEntry(
          number: t.substring(0, idx).trim(),
          name: t.substring(idx + 1).trim(),
        ),
      );
    }
    return out;
  }

  /// Parses `extra_trains` string list (`CODE|Name`) saved in SharedPreferences.
  static List<TrainEntry> parseExtraTrains(List<String> rows) {
    final out = <TrainEntry>[];
    for (final row in rows) {
      final t = row.trim();
      final idx = t.indexOf('|');
      if (idx <= 0 || idx == t.length - 1) continue;
      out.add(
        TrainEntry(
          number: t.substring(0, idx).trim(),
          name: t.substring(idx + 1).trim(),
        ),
      );
    }
    return out;
  }

  /// Merges user-saved `extra_trains` ahead of bundled trains (deduplicated by number).
  static List<TrainEntry> mergeTrains(
    List<TrainEntry> bundled,
    List<String> extraRows,
  ) {
    if (extraRows.isEmpty) return bundled;
    final extra = parseExtraTrains(extraRows);
    if (extra.isEmpty) return bundled;
    final seen = <String>{};
    final out = <TrainEntry>[];
    for (final tr in extra) {
      if (seen.add(tr.number)) out.add(tr);
    }
    for (final tr in bundled) {
      if (seen.add(tr.number)) out.add(tr);
    }
    return out;
  }

  static List<StationEntry> filterStations(
    List<StationEntry> stations,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return stations;
    return stations
        .where(
          (s) =>
              s.code.toLowerCase().contains(q) ||
              s.name.toLowerCase().contains(q),
        )
        .toList();
  }

  static List<TrainEntry> filterTrains(
    List<TrainEntry> trains,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return trains;
    return trains
        .where(
          (tr) =>
              tr.number.toLowerCase().contains(q) ||
              tr.name.toLowerCase().contains(q),
        )
        .toList();
  }

  /// Attempts to load real staged `assets/stations.txt` from the Flutter bundle.
  /// Returns an empty list if not staged (never silently substitutes fake data).
  static Future<List<StationEntry>> loadBundledStations() async {
    try {
      return parseStations(await rootBundle.loadString(stationsAssetPath));
    } catch (_) {
      return const <StationEntry>[];
    }
  }

  /// Attempts to load real staged `assets/trains.txt` from the Flutter bundle.
  /// Returns an empty list if not staged (never silently substitutes fake data).
  static Future<List<TrainEntry>> loadBundledTrains() async {
    try {
      return parseTrains(await rootBundle.loadString(trainsAssetPath));
    } catch (_) {
      return const <TrainEntry>[];
    }
  }

  /// Loads both staged APK catalogs concurrently at app startup.
  static Future<BundledCatalog> loadBundledCatalog() async {
    final results = await Future.wait<Object>(<Future<Object>>[
      loadBundledStations(),
      loadBundledTrains(),
    ]);
    final stations = results[0] as List<StationEntry>;
    final trains = results[1] as List<TrainEntry>;
    return BundledCatalog(
      stations: stations,
      trains: trains,
      stationsLoadedFromAsset: stations.isNotEmpty,
      trainsLoadedFromAsset: trains.isNotEmpty,
    );
  }
}
