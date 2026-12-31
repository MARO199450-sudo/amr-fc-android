import 'dart:math';

import 'package:uuid/uuid.dart';

import '../data/formations.dart';
import '../models/fifa_models.dart';
import 'chemistry_service.dart';

class SimTickResult {
  SimTickResult({
    required this.minute,
    required this.homeScoreDelta,
    required this.awayScoreDelta,
    required this.ballX,
    required this.ballY,
    required this.activeSide,
    required this.homePasses,
    required this.awayPasses,
    required this.homeTackles,
    required this.awayTackles,
    required this.homeShots,
    required this.awayShots,
    required this.homeShotsOnTarget,
    required this.awayShotsOnTarget,
    required this.homeXg,
    required this.awayXg,
    required this.homeCorners,
    required this.awayCorners,
    required this.homeYellow,
    required this.awayYellow,
    required this.events,
    required this.ratingsDelta,
  });

  final int minute;
  final int homeScoreDelta;
  final int awayScoreDelta;
  final double ballX;
  final double ballY;
  final String activeSide;
  final int homePasses;
  final int awayPasses;
  final int homeTackles;
  final int awayTackles;
  final int homeShots;
  final int awayShots;
  final int homeShotsOnTarget;
  final int awayShotsOnTarget;
  final double homeXg;
  final double awayXg;
  final int homeCorners;
  final int awayCorners;
  final int homeYellow;
  final int awayYellow;
  final List<MatchEvent> events;
  final Map<String, double> ratingsDelta;
}

class MatchEngine {
  static final _rng = Random();
  static const _uuid = Uuid();

  static ({double att, double mid, double def, double poss}) _styleBonus(
    TacticalStyle style,
  ) =>
      switch (style) {
        TacticalStyle.attacking => (att: 4.5, mid: 0, def: -3.0, poss: 1),
        TacticalStyle.possession => (att: 0.5, mid: 5.0, def: 1.0, poss: 8),
        TacticalStyle.counter => (att: 2.5, mid: -2.0, def: 4.0, poss: -6),
        TacticalStyle.balanced => (att: 1.5, mid: 1.5, def: 1.5, poss: 0),
      };

  static PlayerCard? _pickWeightedPlayer(
    Squad squad,
    Map<String, PlayerCard> cardsById,
    List<PositionGroup> preferred,
  ) {
    final formation = Formations.byId(squad.formation);
    final candidates = <({PlayerCard card, double weight})>[];

    for (var i = 0; i < squad.starters.length; i++) {
      final id = squad.starters[i];
      if (id == null) continue;
      final card = cardsById[id];
      if (card == null) continue;
      final group = formation.slots[i].role.group;
      var weight = 1.0;
      if (preferred.first == group) {
        weight = 9.0;
      } else if (preferred.contains(group)) {
        weight = 4.0;
      } else if (group == PositionGroup.gk) {
        weight = 0.05;
      }
      if (preferred.first == PositionGroup.att) {
        weight *= 0.6 + card.stats.sho / 100.0;
      }
      candidates.add((card: card, weight: weight));
    }

    if (candidates.isEmpty) return null;
    final total = candidates.fold<double>(0, (s, c) => s + c.weight);
    var r = _rng.nextDouble() * total;
    for (final c in candidates) {
      r -= c.weight;
      if (r <= 0) return c.card;
    }
    return candidates.first.card;
  }

  static PlayerCard? _getGk(Squad squad, Map<String, PlayerCard> cardsById) {
    final gkId = squad.starters.isNotEmpty ? squad.starters.first : null;
    if (gkId != null && cardsById.containsKey(gkId)) return cardsById[gkId];
    for (final id in squad.starters) {
      if (id != null && cardsById.containsKey(id)) return cardsById[id];
    }
    return null;
  }

  static SimTickResult simulateMinute(
    int minute,
    Squad home,
    Squad away,
    Map<String, PlayerCard> cardsById,
  ) {
    final hMetrics = ChemistryService.calculateSquadMetrics(home, cardsById);
    final aMetrics = ChemistryService.calculateSquadMetrics(away, cardsById);
    final hTac = _styleBonus(home.tacticalStyle);
    final aTac = _styleBonus(away.tacticalStyle);

    final hChem = 0.88 + (hMetrics.chemistry / 100.0) * 0.14;
    final aChem = 0.88 + (aMetrics.chemistry / 100.0) * 0.14;

    final hMid = ((hMetrics.mid > 0 ? hMetrics.mid : 72) + hTac.mid) * hChem;
    final aMid = ((aMetrics.mid > 0 ? aMetrics.mid : 72) + aTac.mid) * aChem;
    final hAtt = ((hMetrics.att > 0 ? hMetrics.att : 72) + hTac.att) * hChem;
    final aAtt = ((aMetrics.att > 0 ? aMetrics.att : 72) + aTac.att) * aChem;
    final hDef = ((hMetrics.def > 0 ? hMetrics.def : 72) + hTac.def) * hChem;
    final aDef = ((aMetrics.def > 0 ? aMetrics.def : 72) + aTac.def) * aChem;

    final midDiff = (hMid + hTac.poss - (aMid + aTac.poss)) * 0.015;
    final homeProb = (0.52 + midDiff).clamp(0.22, 0.78);
    final isHome = _rng.nextDouble() < homeProb;
    final activeSide = isHome ? 'home' : 'away';

    int hScore = 0, aScore = 0;
    int hShots = 0, aShots = 0;
    int hSot = 0, aSot = 0;
    double hXg = 0, aXg = 0;
    int hCorners = 0, aCorners = 0;
    int hYellow = 0, aYellow = 0;
    final events = <MatchEvent>[];
    final ratings = <String, double>{};

    final hPasses = isHome ? 5 + _rng.nextInt(5) : 2 + _rng.nextInt(3);
    final aPasses = !isHome ? 5 + _rng.nextInt(5) : 2 + _rng.nextInt(3);
    final hTackles = !isHome && _rng.nextDouble() < 0.28 ? 1 : 0;
    final aTackles = isHome && _rng.nextDouble() < 0.28 ? 1 : 0;

    double ballX = isHome ? 52 + _rng.nextDouble() * 28 : 20 + _rng.nextDouble() * 28;
    double ballY = 18 + _rng.nextDouble() * 64;

    final atkSquad = isHome ? home : away;
    final defSquad = isHome ? away : home;
    final atkPower = isHome ? hAtt : aAtt;
    final defPower = isHome ? aDef : hDef;

    final edge = (atkPower - defPower) * 0.0045;
    final chanceProb = (0.18 + edge).clamp(0.11, 0.32);

    if (_rng.nextDouble() < chanceProb) {
      final shooter =
          _pickWeightedPlayer(atkSquad, cardsById, [PositionGroup.att, PositionGroup.mid]);
      final assister =
          _pickWeightedPlayer(atkSquad, cardsById, [PositionGroup.mid, PositionGroup.att]);
      final gk = _getGk(defSquad, cardsById);

      ballX = isHome ? 85 + _rng.nextDouble() * 10 : 5 + _rng.nextDouble() * 10;
      ballY = 30 + _rng.nextDouble() * 40;

      if (isHome) {
        hShots = 1;
      } else {
        aShots = 1;
      }

      final shooterScore = shooter != null
          ? shooter.stats.sho * 0.55 + shooter.stats.dri * 0.25 + shooter.stats.pac * 0.20
          : 75.0;
      final assistBonus = assister != null ? (assister.stats.pas - 75) * 0.0012 : 0.0;
      final gkScore = gk != null
          ? gk.ovr * 0.55 + (gk.stats.dri * 0.25 + gk.stats.sho * 0.20)
          : 75.0;
      final shotQuality =
          0.14 + max(-0.04, (shooterScore - gkScore) * 0.004) + assistBonus;
      final xgAdded = 0.08 + _rng.nextDouble() * 0.26;
      if (isHome) {
        hXg = xgAdded;
      } else {
        aXg = xgAdded;
      }

      final roll = _rng.nextDouble();
      final goalThreshold = (shotQuality + edge * 1.4).clamp(0.12, 0.38);

      if (roll < goalThreshold) {
        if (isHome) {
          hScore = 1;
          hSot = 1;
        } else {
          aScore = 1;
          aSot = 1;
        }
        ballX = isHome ? 96 : 4;
        ballY = 50;
        if (shooter != null) ratings[shooter.id] = (ratings[shooter.id] ?? 0) + 1.1;
        if (assister != null && assister.id != shooter?.id) {
          ratings[assister.id] = (ratings[assister.id] ?? 0) + 0.65;
        }
        final assistText = (assister != null && assister.id != shooter?.id)
            ? ' بعد تمريرة حاسمة من ${assister.name}'
            : '';
        events.add(MatchEvent(
          id: _uuid.v4(),
          minute: minute,
          side: activeSide,
          type: 'goal',
          text:
              'هدف رائع لـ ${atkSquad.name}! ${shooter?.name ?? 'المهاجم'} يسجل$assistText.',
          primaryPlayerId: shooter?.id,
          secondaryPlayerId: assister?.id,
        ));
      } else if (roll < goalThreshold + 0.34) {
        if (isHome) {
          hSot = 1;
          if (_rng.nextDouble() < 0.45) hCorners = 1;
        } else {
          aSot = 1;
          if (_rng.nextDouble() < 0.45) aCorners = 1;
        }
        if (gk != null) ratings[gk.id] = (ratings[gk.id] ?? 0) + 0.35;
        events.add(MatchEvent(
          id: _uuid.v4(),
          minute: minute,
          side: activeSide,
          type: 'save',
          text:
              'تصدٍ مذهل من ${gk?.name ?? 'الحارس'} يحرم ${shooter?.name ?? 'المهاجم'}!',
          primaryPlayerId: gk?.id,
          secondaryPlayerId: shooter?.id,
        ));
      } else if (roll < goalThreshold + 0.44) {
        events.add(MatchEvent(
          id: _uuid.v4(),
          minute: minute,
          side: activeSide,
          type: 'woodwork',
          text:
              'العارضة تتعاطف مع ${defSquad.name} وترد تسديدة ${shooter?.name ?? 'المهاجم'}!',
          primaryPlayerId: shooter?.id,
        ));
      } else if (_rng.nextDouble() < 0.42) {
        events.add(MatchEvent(
          id: _uuid.v4(),
          minute: minute,
          side: activeSide,
          type: 'chance',
          text:
              'فرصة خطيرة لـ ${atkSquad.name} بتسديدة ${shooter?.name ?? 'اللاعب'} بجوار القائم.',
          primaryPlayerId: shooter?.id,
        ));
      }
    } else if (_rng.nextDouble() < 0.032) {
      final cardHome = _rng.nextBool();
      final foulSquad = cardHome ? home : away;
      final defender = _pickWeightedPlayer(
          foulSquad, cardsById, [PositionGroup.def, PositionGroup.mid]);
      if (cardHome) {
        hYellow = 1;
      } else {
        aYellow = 1;
      }
      if (defender != null) {
        ratings[defender.id] = (ratings[defender.id] ?? 0) - 0.2;
      }
      events.add(MatchEvent(
        id: _uuid.v4(),
        minute: minute,
        side: cardHome ? 'home' : 'away',
        type: 'yellow_card',
        text: 'بطاقة صفراء على ${defender?.name ?? 'المدافع'} (${foulSquad.name}).',
        primaryPlayerId: defender?.id,
      ));
    }

    return SimTickResult(
      minute: minute,
      homeScoreDelta: hScore,
      awayScoreDelta: aScore,
      ballX: ballX,
      ballY: ballY,
      activeSide: activeSide,
      homePasses: hPasses,
      awayPasses: aPasses,
      homeTackles: hTackles,
      awayTackles: aTackles,
      homeShots: hShots,
      awayShots: aShots,
      homeShotsOnTarget: hSot,
      awayShotsOnTarget: aSot,
      homeXg: hXg,
      awayXg: aXg,
      homeCorners: hCorners,
      awayCorners: aCorners,
      homeYellow: hYellow,
      awayYellow: aYellow,
      events: events,
      ratingsDelta: ratings,
    );
  }
}
