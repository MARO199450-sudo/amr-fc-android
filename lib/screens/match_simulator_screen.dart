import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/fifa_models.dart';
import '../services/match_engine.dart';

class MatchSimulatorScreen extends StatefulWidget {
  const MatchSimulatorScreen({
    super.key,
    required this.squads,
    required this.cards,
    required this.onMatchFinished,
  });

  final List<Squad> squads;
  final List<PlayerCard> cards;
  final Future<void> Function(MatchRecord match) onMatchFinished;

  @override
  State<MatchSimulatorScreen> createState() => _MatchSimulatorScreenState();
}

class _MatchSimulatorScreenState extends State<MatchSimulatorScreen> {
  static const _uuid = Uuid();
  String? _homeId;
  String? _awayId;

  Timer? _timer;
  bool _running = false;
  int _minute = 0;
  int _homeScore = 0;
  int _awayScore = 0;
  int _homeTicks = 0;
  int _hShots = 0, _aShots = 0;
  int _hSot = 0, _aSot = 0;
  double _hXg = 0, _aXg = 0;
  int _hPasses = 0, _aPasses = 0;
  int _hTackles = 0, _aTackles = 0;
  int _hCorners = 0, _aCorners = 0;
  int _hYellow = 0, _aYellow = 0;
  double _ballX = 50, _ballY = 50;
  final List<MatchEvent> _events = [];
  final Map<String, double> _ratings = {};

  @override
  void initState() {
    super.initState();
    _syncIds();
  }

  void _syncIds() {
    if (widget.squads.isNotEmpty) {
      _homeId ??= widget.squads.first.id;
      _awayId ??= widget.squads.length > 1 ? widget.squads[1].id : widget.squads.first.id;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetState() {
    _timer?.cancel();
    _running = false;
    _minute = 0;
    _homeScore = 0;
    _awayScore = 0;
    _homeTicks = 0;
    _hShots = 0;
    _aShots = 0;
    _hSot = 0;
    _aSot = 0;
    _hXg = 0;
    _aXg = 0;
    _hPasses = 0;
    _aPasses = 0;
    _hTackles = 0;
    _aTackles = 0;
    _hCorners = 0;
    _aCorners = 0;
    _hYellow = 0;
    _aYellow = 0;
    _ballX = 50;
    _ballY = 50;
    _events.clear();
    _ratings.clear();
  }

  void _stepMinute(Squad home, Squad away, Map<String, PlayerCard> cardsById) {
    _minute++;
    final res = MatchEngine.simulateMinute(_minute, home, away, cardsById);
    _homeScore += res.homeScoreDelta;
    _awayScore += res.awayScoreDelta;
    if (res.activeSide == 'home') _homeTicks++;
    _hShots += res.homeShots;
    _aShots += res.awayShots;
    _hSot += res.homeShotsOnTarget;
    _aSot += res.awayShotsOnTarget;
    _hXg += res.homeXg;
    _aXg += res.awayXg;
    _hPasses += res.homePasses;
    _aPasses += res.awayPasses;
    _hTackles += res.homeTackles;
    _aTackles += res.awayTackles;
    _hCorners += res.homeCorners;
    _aCorners += res.awayCorners;
    _hYellow += res.homeYellow;
    _aYellow += res.awayYellow;
    _ballX = res.ballX;
    _ballY = res.ballY;
    _events.insertAll(0, res.events);
    res.ratingsDelta.forEach((k, v) => _ratings[k] = (_ratings[k] ?? 6.5) + v);
  }

  Future<void> _finishMatch(Squad home, Squad away, Map<String, PlayerCard> cardsById) async {
    _timer?.cancel();
    _running = false;
    final hPoss = _minute > 0 ? ((_homeTicks / _minute) * 100).round().clamp(20, 80) : 50;

    String? motmId;
    double best = 0;
    _ratings.forEach((id, r) {
      if (r > best) {
        best = r;
        motmId = id;
      }
    });
    final motmCard = motmId != null ? cardsById[motmId!] : null;

    final record = MatchRecord(
      id: 'match-${_uuid.v4().substring(0, 12)}',
      playedAt: DateTime.now().millisecondsSinceEpoch,
      homeSquadId: home.id,
      awaySquadId: away.id,
      homeSquadName: home.name,
      awaySquadName: away.name,
      homeFormation: home.formation,
      awayFormation: away.formation,
      homeScore: _homeScore,
      awayScore: _awayScore,
      motmCardId: motmCard?.id,
      motmName: motmCard?.displayTitle,
      motmRating: best > 0 ? best.clamp(6.0, 10.0) : null,
      homeStats: TeamMatchStats(
        possession: hPoss,
        shots: _hShots,
        shotsOnTarget: _hSot,
        xg: _hXg,
        passes: _hPasses,
        tackles: _hTackles,
        corners: _hCorners,
        yellowCards: _hYellow,
      ),
      awayStats: TeamMatchStats(
        possession: 100 - hPoss,
        shots: _aShots,
        shotsOnTarget: _aSot,
        xg: _aXg,
        passes: _aPasses,
        tackles: _aTackles,
        corners: _aCorners,
        yellowCards: _aYellow,
      ),
      events: List.from(_events.reversed),
    );
    await widget.onMatchFinished(record);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('انتهت المباراة وتم حفظ النتيجة في السجل السحابي!')),
      );
    }
  }

  void _startLive(Squad home, Squad away) {
    _resetState();
    final cardsById = {for (final c in widget.cards) c.id: c};
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(milliseconds: 140), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _stepMinute(home, away, cardsById));
      if (_minute >= 90) {
        _finishMatch(home, away, cardsById);
        setState(() {});
      }
    });
  }

  void _simulateInstant(Squad home, Squad away) {
    _resetState();
    final cardsById = {for (final c in widget.cards) c.id: c};
    setState(() {
      for (var i = 0; i < 90; i++) {
        _stepMinute(home, away, cardsById);
      }
    });
    _finishMatch(home, away, cardsById);
  }

  @override
  Widget build(BuildContext context) {
    _syncIds();
    if (widget.squads.isEmpty) {
      return const Center(child: Text('لا توجد تشكيلات للمحاكاة.'));
    }
    final home = widget.squads.firstWhere((s) => s.id == _homeId, orElse: () => widget.squads.first);
    final away = widget.squads.firstWhere((s) => s.id == _awayId, orElse: () => widget.squads.last);
    final hPoss = _minute > 0 ? ((_homeTicks / _minute) * 100).round().clamp(20, 80) : 50;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: home.id,
                decoration: const InputDecoration(labelText: 'صاحب الأرض'),
                items: [for (final s in widget.squads) DropdownMenuItem(value: s.id, child: Text(s.name))],
                onChanged: _running ? null : (v) => setState(() => _homeId = v),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: away.id,
                decoration: const InputDecoration(labelText: 'الضيف'),
                items: [for (final s in widget.squads) DropdownMenuItem(value: s.id, child: Text(s.name))],
                onChanged: _running ? null : (v) => setState(() => _awayId = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Scoreboard
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text("$_minute'", style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Text(home.name, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Text(
                      '$_homeScore  -  $_awayScore',
                      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
                    ),
                    Expanded(
                      child: Text(away.name, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Mini radar pitch
                Container(
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFF14532D),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: LayoutBuilder(
                    builder: (_, c) => Stack(
                      children: [
                        Center(child: Container(width: 1, color: Colors.white24)),
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 120),
                          left: (_ballX / 100) * (c.maxWidth - 14),
                          top: (_ballY / 100) * (c.maxHeight - 14),
                          child: Container(
                            width: 14,
                            height: 14,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 4)],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _running ? null : () => _startLive(home, away),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('محاكاة مباشرة'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _running ? null : () => _simulateInstant(home, away),
                        icon: const Icon(Icons.bolt_rounded),
                        label: const Text('نتيجة فورية'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        // Live Stats
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _statRow('الاستحواذ', '$hPoss%', '${100 - hPoss}%'),
                _statRow('التسديدات', '$_hShots', '$_aShots'),
                _statRow('على المرمى', '$_hSot', '$_aSot'),
                _statRow('xG', _hXg.toStringAsFixed(2), _aXg.toStringAsFixed(2)),
                _statRow('التمريرات', '$_hPasses', '$_aPasses'),
                _statRow('البطاقات الصفراء', '$_hYellow', '$_aYellow'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('أحداث المباراة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (_events.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('ابدأ المحاكاة لمشاهدة أحداث المباراة', textAlign: TextAlign.center),
          )
        else
          for (final ev in _events.take(25))
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: ev.type == 'goal'
                      ? const Color(0xFF10B981)
                      : ev.type == 'yellow_card'
                          ? const Color(0xFFF59E0B)
                          : Colors.white12,
                  child: Text(
                    "${ev.minute}'",
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black),
                  ),
                ),
                title: Text(ev.text, style: const TextStyle(fontSize: 13)),
              ),
            ),
      ],
    );
  }

  Widget _statRow(String label, String left, String right) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(width: 56, child: Text(left, style: const TextStyle(fontWeight: FontWeight.w800))),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            SizedBox(
              width: 56,
              child: Text(right, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
}
