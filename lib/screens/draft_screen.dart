import 'dart:math';

import 'package:flutter/material.dart';

import '../models/fifa_models.dart';
import '../widgets/fifa_card_widget.dart';

class DraftScreen extends StatefulWidget {
  const DraftScreen({super.key, required this.cards});
  final List<PlayerCard> cards;

  @override
  State<DraftScreen> createState() => _DraftScreenState();
}

class _DraftScreenState extends State<DraftScreen> {
  final _rng = Random();
  int _mode = 0; // 0 = Hidden Player, 1 = Secret Box
  int _round = 1;
  bool _revealed = false;
  PlayerCard? _cardA;
  PlayerCard? _cardB;
  int? _pickedBox;
  List<PlayerCard> _boxes = [];

  final List<PlayerCard> _teamA = [];
  final List<PlayerCard> _teamB = [];

  void _startNewDraft() {
    setState(() {
      _round = 1;
      _teamA.clear();
      _teamB.clear();
      _revealed = false;
      _pickedBox = null;
    });
    _dealRound();
  }

  void _dealRound() {
    if (widget.cards.length < 2) return;
    final pool = List<PlayerCard>.from(widget.cards)..shuffle(_rng);
    setState(() {
      _revealed = false;
      _pickedBox = null;
      _cardA = pool[0];
      _cardB = pool[1];
      _boxes = pool.take(min(3, pool.length)).toList();
    });
  }

  void _pickHidden(bool pickVisible) {
    if (_cardA == null || _cardB == null) return;
    setState(() {
      _revealed = true;
      if (pickVisible) {
        _teamA.add(_cardA!);
        _teamB.add(_cardB!);
      } else {
        _teamA.add(_cardB!);
        _teamB.add(_cardA!);
      }
      _round++;
    });
  }

  void _pickBox(int idx) {
    if (_pickedBox != null || idx >= _boxes.length) return;
    setState(() {
      _pickedBox = idx;
      if (_round.isOdd) {
        _teamA.add(_boxes[idx]);
      } else {
        _teamB.add(_boxes[idx]);
      }
      _round++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.cards.length < 2) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'أضف كارتين على الأقل من تبويب "الكروت" لتشغيل تحديات المسودة.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('اللاعب المخفي')),
            ButtonSegment(value: 1, label: Text('الصناديق السرية')),
          ],
          selected: {_mode},
          onSelectionChanged: (s) {
            setState(() => _mode = s.first);
            _dealRound();
          },
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('الجولة $_round', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            OutlinedButton.icon(
              onPressed: _startNewDraft,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('مسودة جديدة'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_cardA == null)
          FilledButton.icon(
            onPressed: _dealRound,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('ابدأ الجولة'),
          )
        else if (_mode == 0)
          _buildHiddenPlayerRound()
        else
          _buildSecretBoxRound(),
        const SizedBox(height: 20),
        _teamSummary('الفريق الأول (${_teamA.length})', _teamA, const Color(0xFF10B981)),
        const SizedBox(height: 10),
        _teamSummary('الفريق الثاني (${_teamB.length})', _teamB, const Color(0xFF3B82F6)),
      ],
    );
  }

  Widget _buildHiddenPlayerRound() => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  FifaCardWidget(card: _cardA!, width: 132),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _revealed ? null : () => _pickHidden(true),
                    child: const Text('اختر الظاهر'),
                  ),
                ],
              ),
              Column(
                children: [
                  _revealed
                      ? FifaCardWidget(card: _cardB!, width: 132)
                      : Container(
                          width: 132,
                          height: 132 * 1.38,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                            ),
                            border: Border.all(color: const Color(0xFFF59E0B), width: 2),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.help_outline_rounded, size: 46, color: Color(0xFFF59E0B)),
                              SizedBox(height: 6),
                              Text('لاعب مخفي', style: TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: _revealed ? null : () => _pickHidden(false),
                    child: const Text('اختر المخفي'),
                  ),
                ],
              ),
            ],
          ),
          if (_revealed) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _dealRound,
              icon: const Icon(Icons.navigate_next_rounded),
              label: const Text('الجولة التالية'),
            ),
          ],
        ],
      );

  Widget _buildSecretBoxRound() => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var i = 0; i < _boxes.length; i++)
                GestureDetector(
                  onTap: () => _pickBox(i),
                  child: _pickedBox != null
                      ? FifaCardWidget(card: _boxes[i], width: 104)
                      : Container(
                          width: 104,
                          height: 144,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7C3AED), Color(0xFF4C1D95)],
                            ),
                            border: Border.all(color: Colors.amber, width: 1.5),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.inventory_2_rounded, color: Colors.amber, size: 36),
                              const SizedBox(height: 6),
                              Text('صندوق ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                ),
            ],
          ),
          if (_pickedBox != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _dealRound,
              icon: const Icon(Icons.navigate_next_rounded),
              label: const Text('الجولة التالية'),
            ),
          ],
        ],
      );

  Widget _teamSummary(String title, List<PlayerCard> list, Color color) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: list.isEmpty
                    ? [const Text('لا يوجد لاعبون بعد', style: TextStyle(color: Colors.white54))]
                    : [
                        for (final c in list)
                          Chip(label: Text('${c.ovr} ${c.displayTitle} (${c.position.code})')),
                      ],
              ),
            ],
          ),
        ),
      );
}
