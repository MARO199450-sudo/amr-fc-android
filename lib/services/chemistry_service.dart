import '../data/formations.dart';
import '../models/fifa_models.dart';

enum PositionFit { exact, close, out }

class ChemistryService {
  static const Map<PlayerPosition, List<PlayerPosition>> _adjacent = {
    PlayerPosition.gk: [],
    PlayerPosition.cb: [PlayerPosition.cdm, PlayerPosition.lb, PlayerPosition.rb],
    PlayerPosition.lb: [
      PlayerPosition.cb,
      PlayerPosition.lm,
      PlayerPosition.lw,
      PlayerPosition.cdm,
    ],
    PlayerPosition.rb: [
      PlayerPosition.cb,
      PlayerPosition.rm,
      PlayerPosition.rw,
      PlayerPosition.cdm,
    ],
    PlayerPosition.cdm: [
      PlayerPosition.cm,
      PlayerPosition.cb,
      PlayerPosition.cam,
      PlayerPosition.lm,
      PlayerPosition.rm,
    ],
    PlayerPosition.cm: [
      PlayerPosition.cdm,
      PlayerPosition.cam,
      PlayerPosition.lm,
      PlayerPosition.rm,
      PlayerPosition.lw,
      PlayerPosition.rw,
    ],
    PlayerPosition.cam: [
      PlayerPosition.cm,
      PlayerPosition.st,
      PlayerPosition.cf,
      PlayerPosition.lm,
      PlayerPosition.rm,
      PlayerPosition.lw,
      PlayerPosition.rw,
      PlayerPosition.cdm,
    ],
    PlayerPosition.lm: [
      PlayerPosition.lw,
      PlayerPosition.cm,
      PlayerPosition.cam,
      PlayerPosition.lb,
      PlayerPosition.cdm,
      PlayerPosition.rm,
      PlayerPosition.cf,
    ],
    PlayerPosition.rm: [
      PlayerPosition.rw,
      PlayerPosition.cm,
      PlayerPosition.cam,
      PlayerPosition.rb,
      PlayerPosition.cdm,
      PlayerPosition.lm,
      PlayerPosition.cf,
    ],
    PlayerPosition.lw: [
      PlayerPosition.lm,
      PlayerPosition.rw,
      PlayerPosition.cam,
      PlayerPosition.cf,
      PlayerPosition.st,
      PlayerPosition.lb,
      PlayerPosition.cm,
    ],
    PlayerPosition.rw: [
      PlayerPosition.rm,
      PlayerPosition.lw,
      PlayerPosition.cam,
      PlayerPosition.cf,
      PlayerPosition.st,
      PlayerPosition.rb,
      PlayerPosition.cm,
    ],
    PlayerPosition.cf: [
      PlayerPosition.st,
      PlayerPosition.cam,
      PlayerPosition.lw,
      PlayerPosition.rw,
      PlayerPosition.lm,
      PlayerPosition.rm,
    ],
    PlayerPosition.st: [
      PlayerPosition.cf,
      PlayerPosition.cam,
      PlayerPosition.lw,
      PlayerPosition.rw,
      PlayerPosition.lm,
      PlayerPosition.rm,
    ],
  };

  static PositionFit getPositionFit(PlayerPosition cardPos, PlayerPosition slotRole) {
    if (cardPos == slotRole) return PositionFit.exact;
    if (_adjacent[slotRole]?.contains(cardPos) ?? false) return PositionFit.close;
    return PositionFit.out;
  }

  static int getEffectiveOvr(PlayerCard card, PlayerPosition slotRole) {
    final fit = getPositionFit(card.position, slotRole);
    return switch (fit) {
      PositionFit.exact => card.ovr,
      PositionFit.close => (card.ovr - 3).clamp(40, 99),
      PositionFit.out => (card.ovr - 11).clamp(40, 99),
    };
  }

  static SquadMetrics calculateSquadMetrics(
    Squad squad,
    Map<String, PlayerCard> cardsById,
  ) {
    final formation = Formations.byId(squad.formation);
    var filledCount = 0;
    var totalEffectiveOvr = 0;
    var chemistryPoints = 0.0;

    double attSum = 0;
    int attCount = 0;
    double midSum = 0;
    int midCount = 0;
    double defSum = 0;
    int defCount = 0;

    for (var i = 0; i < formation.slots.length; i++) {
      final slot = formation.slots[i];
      final cardId = i < squad.starters.length ? squad.starters[i] : null;
      if (cardId == null) continue;
      final card = cardsById[cardId];
      if (card == null) continue;

      filledCount++;
      final eff = getEffectiveOvr(card, slot.role);
      totalEffectiveOvr += eff;

      final fit = getPositionFit(card.position, slot.role);
      chemistryPoints += switch (fit) {
        PositionFit.exact => 9.1,
        PositionFit.close => 6.2,
        PositionFit.out => 2.2,
      };
      final mult = switch (fit) {
        PositionFit.exact => 1.0,
        PositionFit.close => 0.96,
        PositionFit.out => 0.87,
      };
      final s = card.stats;

      switch (slot.role.group) {
        case PositionGroup.att:
          final att = (s.pac * 0.24 + s.sho * 0.44 + s.dri * 0.26 + s.pas * 0.06) * mult;
          attSum += eff * 0.45 + att * 0.55;
          attCount++;
        case PositionGroup.mid:
          final mid =
              (s.pas * 0.38 + s.dri * 0.28 + s.sho * 0.12 + s.def * 0.12 + s.phy * 0.10) *
                  mult;
          midSum += eff * 0.45 + mid * 0.55;
          midCount++;
        case PositionGroup.gk:
          final gk =
              (s.pac * 0.20 + s.sho * 0.20 + s.pas * 0.12 + s.dri * 0.24 + s.phy * 0.24) *
                  mult;
          defSum += eff * 0.55 + gk * 0.45;
          defCount++;
        case PositionGroup.def:
          final df = (s.def * 0.46 + s.phy * 0.28 + s.pac * 0.18 + s.pas * 0.08) * mult;
          defSum += eff * 0.45 + df * 0.55;
          defCount++;
      }
    }

    return SquadMetrics(
      ovr: filledCount > 0 ? (totalEffectiveOvr / 11).round() : 0,
      att: attCount > 0 ? (attSum / attCount).round() : 0,
      mid: midCount > 0 ? (midSum / midCount).round() : 0,
      def: defCount > 0 ? (defSum / defCount).round() : 0,
      chemistry: chemistryPoints.round().clamp(0, 100),
      filledCount: filledCount,
    );
  }

  static CardStats generateDefaultStats(PlayerPosition pos, int ovr) {
    int c(num n) => n.round().clamp(35, 99);
    return switch (pos) {
      PlayerPosition.gk => CardStats(
          pac: c(ovr - 2),
          sho: c(ovr - 4),
          pas: c(ovr - 6),
          dri: c(ovr + 1),
          def: c(ovr - 32),
          phy: c(ovr - 1),
        ),
      PlayerPosition.cb => CardStats(
          pac: c(ovr - 11),
          sho: c(ovr - 28),
          pas: c(ovr - 14),
          dri: c(ovr - 15),
          def: c(ovr + 2),
          phy: c(ovr + 1),
        ),
      PlayerPosition.lb || PlayerPosition.rb => CardStats(
          pac: c(ovr + 3),
          sho: c(ovr - 17),
          pas: c(ovr - 6),
          dri: c(ovr - 5),
          def: c(ovr - 3),
          phy: c(ovr - 6),
        ),
      PlayerPosition.cdm => CardStats(
          pac: c(ovr - 10),
          sho: c(ovr - 12),
          pas: c(ovr - 2),
          dri: c(ovr - 5),
          def: c(ovr + 1),
          phy: c(ovr - 1),
        ),
      PlayerPosition.cm => CardStats(
          pac: c(ovr - 8),
          sho: c(ovr - 7),
          pas: c(ovr + 2),
          dri: c(ovr),
          def: c(ovr - 8),
          phy: c(ovr - 6),
        ),
      PlayerPosition.cam => CardStats(
          pac: c(ovr - 5),
          sho: c(ovr - 2),
          pas: c(ovr + 3),
          dri: c(ovr + 3),
          def: c(ovr - 32),
          phy: c(ovr - 15),
        ),
      PlayerPosition.lm || PlayerPosition.rm => CardStats(
          pac: c(ovr + 3),
          sho: c(ovr - 5),
          pas: c(ovr + 1),
          dri: c(ovr + 2),
          def: c(ovr - 22),
          phy: c(ovr - 11),
        ),
      PlayerPosition.lw || PlayerPosition.rw => CardStats(
          pac: c(ovr + 5),
          sho: c(ovr - 4),
          pas: c(ovr - 4),
          dri: c(ovr + 4),
          def: c(ovr - 36),
          phy: c(ovr - 16),
        ),
      PlayerPosition.cf => CardStats(
          pac: c(ovr + 1),
          sho: c(ovr + 2),
          pas: c(ovr - 1),
          dri: c(ovr + 3),
          def: c(ovr - 36),
          phy: c(ovr - 8),
        ),
      PlayerPosition.st => CardStats(
          pac: c(ovr - 1),
          sho: c(ovr + 3),
          pas: c(ovr - 10),
          dri: c(ovr - 2),
          def: c(ovr - 40),
          phy: c(ovr - 4),
        ),
    };
  }
}
