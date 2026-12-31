import 'package:flutter/material.dart';

import '../models/fifa_models.dart';

class MatchHistoryScreen extends StatelessWidget {
  const MatchHistoryScreen({
    super.key,
    required this.matches,
    required this.onClearAll,
  });

  final List<MatchRecord> matches;
  final Future<void> Function() onClearAll;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) {
      return const Center(
        child: Text('لا توجد مباريات مسجلة بعد.'),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('عدد المباريات: ${matches.length}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              TextButton.icon(
                onPressed: onClearAll,
                icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
                label: const Text('مسح السجل', style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
            itemCount: matches.length,
            itemBuilder: (_, i) {
              final m = matches[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Expanded(
                            child: Text(
                              '${m.homeSquadName}\n(${m.homeFormation})',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                          Text(
                            '${m.homeScore} - ${m.awayScore}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF10B981),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${m.awaySquadName}\n(${m.awayFormation})',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      if (m.motmName != null) ...[
                        const Divider(height: 16),
                        Text(
                          'نجم المباراة: ${m.motmName}${m.motmRating != null ? ' (${m.motmRating!.toStringAsFixed(1)})' : ''}',
                          style: const TextStyle(fontSize: 12, color: Color(0xFFF59E0B), fontWeight: FontWeight.w700),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
