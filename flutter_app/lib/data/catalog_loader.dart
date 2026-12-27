// Parser & filtering helpers for original APK `CODE|Name` station and
// `NUMBER|Name` train catalogs (`assets/stations.txt`, `assets/trains.txt`).
// Raw APK asset files are NOT bundled in the public repository; stage them
// locally or supply explicit test fixtures (kept separate from runtime data).
import 'package:flutter/services.dart' show rootBundle;

import '../screens/station_picker_screen.dart';

class TrainEntry {
  const TrainEntry({required this.number, required this.name});
  final String number;
  final String name;
}

class CatalogLoader {
  CatalogLoader._();

  static const String stationsAssetPath = 'assets/stations.txt';
  static const String trainsAssetPath = 'assets/trains.txt';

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
}
