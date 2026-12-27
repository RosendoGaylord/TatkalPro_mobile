// Compatibility UI for the recovered reader. No account data or PNR displayed.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'history_detail.dart';
import 'history_detail_page.dart';
import 'local_history.dart';
import 'history_stats.dart';

class LocalHistoryTile extends StatefulWidget {
  const LocalHistoryTile({super.key, this.reader});
  final Future<String?> Function(String)? reader;
  @override
  State<LocalHistoryTile> createState() => _LocalHistoryTileState();
}

class _LocalHistoryTileState extends State<LocalHistoryTile> {
  Future<String?> _get(String key) async {
    final p = await SharedPreferences.getInstance();
    await p.reload();
    return p.getString(key);
  }

  late Future<LocalHistory> data = LocalHistory.read(widget.reader ?? _get);
  @override
  Widget build(BuildContext context) => FutureBuilder<LocalHistory>(
    future: data,
    builder: (ctx, s) {
      if (s.connectionState != ConnectionState.done)
        return const LinearProgressIndicator();
      final result = s.data;
      if (result == null ||
          result.state == HistoryState.unavailable ||
          result.state == HistoryState.malformed) {
        return ListTile(
          title: Text(
            result?.state == HistoryState.malformed
                ? 'Saved history format not recognized'
                : 'Unable to read saved history',
          ),
          trailing: TextButton(
            onPressed: () => setState(() {
              data = LocalHistory.read(widget.reader ?? _get);
            }),
            child: const Text('Retry'),
          ),
        );
      }
      if (result.rows.isEmpty)
        return const ListTile(title: Text('No local bookings'));
      return ListTile(
        title: Text('Local bookings (${result.rows.length})'),
        onTap: () => Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) {
              final stats = HistoryStats.fromRows(result.rows, DateTime.now());
              return Scaffold(
                appBar: AppBar(title: const Text('Saved bookings')),
                body: ListView.builder(
                  itemCount: result.rows.length + 1,
                  itemBuilder: (rowContext, i) {
                    if (i == 0) {
                      return Padding(
                        padding: const EdgeInsets.all(12),
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            Text('Total ${stats.total}'),
                            Text('Successful ${stats.successful}'),
                            Text('Failed ${stats.failed}'),
                            Text('Success Rate ${stats.displayPercent}%'),
                            Text('This Month ${stats.thisMonth}'),
                          ],
                        ),
                      );
                    }
                    final r = result.rows[i - 1];
                    return ListTile(
                      key: ValueKey('history-detail-$i'),
                      onTap: () {
                        Navigator.of(rowContext).push(
                          MaterialPageRoute<void>(
                            builder: (_) => HistoryDetailPage(
                              detail: HistoryDetail(r),
                            ),
                          ),
                        );
                      },
                      title: Text('${r.from} → ${r.to}'),
                      subtitle: Text(
                        [
                          r.train,
                          r.travelDate,
                          r.travelClass,
                          r.status,
                        ].where((x) => x.isNotEmpty).join(' · '),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
    },
  );
}
