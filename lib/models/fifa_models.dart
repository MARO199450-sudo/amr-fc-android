import 'package:flutter/foundation.dart';

enum PlayerPosition {
  gk('GK', 'حارس مرمى', PositionGroup.gk),
  cb('CB', 'قلب دفاع', PositionGroup.def),
  lb('LB', 'ظهير أيسر', PositionGroup.def),
  rb('RB', 'ظهير أيمن', PositionGroup.def),
  cdm('CDM', 'وسط دفاعي', PositionGroup.mid),
  cm('CM', 'وسط محوري', PositionGroup.mid),
  cam('CAM', 'صانع ألعاب', PositionGroup.mid),
  lm('LM', 'وسط أيسر', PositionGroup.mid),
  rm('RM', 'وسط أيمن', PositionGroup.mid),
  lw('LW', 'جناح أيسر', PositionGroup.att),
  rw('RW', 'جناح أيمن', PositionGroup.att),
  cf('CF', 'مهاجم ثاني', PositionGroup.att),
  st('ST', 'مهاجم صريح', PositionGroup.att);

  const PlayerPosition(this.code, this.labelAr, this.group);
  final String code;
  final String labelAr;
  final PositionGroup group;

  static PlayerPosition fromCode(String? raw) {
    final upper = (raw ?? 'CM').toUpperCase();
    return PlayerPosition.values.firstWhere(
      (p) => p.code == upper,
      orElse: () => PlayerPosition.cm,
    );
  }
}

enum PositionGroup { gk, def, mid, att }

enum CardTier {
  gold('gold', 'ذهبي'),
  icon('icon', 'أيقونة'),
  hero('hero', 'هيرو'),
  toty('toty', 'TOTY'),
  totw('totw', 'TOTW'),
  silver('silver', 'فضي'),
  bronze('bronze', 'برونزي');

  const CardTier(this.code, this.labelAr);
  final String code;
  final String labelAr;

  static CardTier fromCode(String? raw) {
    final lower = (raw ?? 'gold').toLowerCase();
    return CardTier.values.firstWhere(
      (t) => t.code == lower,
      orElse: () => CardTier.gold,
    );
  }
}

enum CardDisplayMode {
  portrait('portrait'),
  fullCard('full-card');

  const CardDisplayMode(this.code);
  final String code;

  static CardDisplayMode fromCode(String? raw) =>
      raw == 'full-card' ? CardDisplayMode.fullCard : CardDisplayMode.portrait;
}

enum TacticalStyle {
  balanced('balanced', 'توازن تكتيكي', 'توزيع متساوٍ بين الدفاع والهجوم'),
  attacking('attacking', 'هجوم ضاغط', 'كثافة هجومية عالية مع قابلية للمرتدات'),
  counter('counter', 'مرتدات سريعة', 'تكتل دفاعي وانطلاقات خاطفة'),
  possession('possession', 'سيطرة واستحواذ', 'تمريرات قصيرة للتحكم بوسط الملعب');

  const TacticalStyle(this.code, this.labelAr, this.summaryAr);
  final String code;
  final String labelAr;
  final String summaryAr;

  static TacticalStyle fromCode(String? raw) => TacticalStyle.values.firstWhere(
        (s) => s.code == raw,
        orElse: () => TacticalStyle.balanced,
      );
}

class CardStats {
  const CardStats({
    required this.pac,
    required this.sho,
    required this.pas,
    required this.dri,
    required this.def,
    required this.phy,
  });

  final int pac;
  final int sho;
  final int pas;
  final int dri;
  final int def;
  final int phy;

  factory CardStats.fromJson(Map<String, dynamic>? json) {
    int parseStat(dynamic v) {
      if (v is num) return v.round().clamp(1, 99);
      return 75;
    }

    return CardStats(
      pac: parseStat(json?['pac']),
      sho: parseStat(json?['sho']),
      pas: parseStat(json?['pas']),
      dri: parseStat(json?['dri']),
      def: parseStat(json?['def']),
      phy: parseStat(json?['phy']),
    );
  }

  Map<String, dynamic> toJson() => {
        'pac': pac,
        'sho': sho,
        'pas': pas,
        'dri': dri,
        'def': def,
        'phy': phy,
      };
}

@immutable
class PlayerCard {
  const PlayerCard({
    required this.id,
    required this.name,
    this.cardLabel,
    required this.ovr,
    required this.position,
    required this.tier,
    required this.displayMode,
    this.imageUrl,
    this.club,
    this.nationality,
    required this.stats,
    this.isCustom = true,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? cardLabel;
  final int ovr;
  final PlayerPosition position;
  final CardTier tier;
  final CardDisplayMode displayMode;
  final String? imageUrl;
  final String? club;
  final String? nationality;
  final CardStats stats;
  final bool isCustom;
  final int createdAt;

  String get displayTitle =>
      (cardLabel != null && cardLabel!.trim().isNotEmpty) ? cardLabel! : name;

  factory PlayerCard.fromRow(Map<String, dynamic> row) {
    final statsRaw = row['stats'];
    final statsMap =
        statsRaw is Map<String, dynamic> ? statsRaw : <String, dynamic>{};
    return PlayerCard(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? 'لاعب',
      cardLabel: row['card_label']?.toString(),
      ovr: (row['ovr'] is num ? (row['ovr'] as num).round() : 80).clamp(40, 99),
      position: PlayerPosition.fromCode(row['position']?.toString()),
      tier: CardTier.fromCode(row['tier']?.toString()),
      displayMode: CardDisplayMode.fromCode(row['display_mode']?.toString()),
      imageUrl: row['image_url']?.toString(),
      club: row['club']?.toString(),
      nationality: row['nationality']?.toString(),
      stats: CardStats.fromJson(statsMap),
      isCustom: row['is_custom'] != false,
      createdAt: (row['client_created_at'] is num)
          ? (row['client_created_at'] as num).toInt()
          : DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toRow(String clubId, {String? authorId}) => {
        'id': id,
        'club_id': clubId,
        'name': name,
        'card_label': cardLabel?.trim().isEmpty == true ? null : cardLabel?.trim(),
        'ovr': ovr.clamp(40, 99),
        'position': position.code,
        'tier': tier.code,
        'display_mode': displayMode.code,
        'image_url': imageUrl?.trim().isEmpty == true ? null : imageUrl?.trim(),
        'club': club?.trim().isEmpty == true ? null : club?.trim(),
        'nationality':
            nationality?.trim().isEmpty == true ? null : nationality?.trim(),
        'stats': stats.toJson(),
        'is_custom': isCustom,
        if (authorId != null) 'author_id': authorId,
        'client_created_at': createdAt,
      };

  PlayerCard copyWith({
    String? id,
    String? name,
    String? cardLabel,
    int? ovr,
    PlayerPosition? position,
    CardTier? tier,
    CardDisplayMode? displayMode,
    String? imageUrl,
    String? club,
    String? nationality,
    CardStats? stats,
    bool? isCustom,
    int? createdAt,
  }) =>
      PlayerCard(
        id: id ?? this.id,
        name: name ?? this.name,
        cardLabel: cardLabel ?? this.cardLabel,
        ovr: ovr ?? this.ovr,
        position: position ?? this.position,
        tier: tier ?? this.tier,
        displayMode: displayMode ?? this.displayMode,
        imageUrl: imageUrl ?? this.imageUrl,
        club: club ?? this.club,
        nationality: nationality ?? this.nationality,
        stats: stats ?? this.stats,
        isCustom: isCustom ?? this.isCustom,
        createdAt: createdAt ?? this.createdAt,
      );
}

class FormationSlot {
  const FormationSlot({
    required this.slotIndex,
    required this.role,
    required this.label,
    required this.x,
    required this.y,
  });

  final int slotIndex;
  final PlayerPosition role;
  final String label;
  final double x; // 0..100
  final double y; // 0..100 (89 GK, 14 ST)
}

class FormationDef {
  const FormationDef({
    required this.id,
    required this.nameAr,
    required this.descriptionAr,
    required this.slots,
  });

  final String id;
  final String nameAr;
  final String descriptionAr;
  final List<FormationSlot> slots;
}

class Squad {
  const Squad({
    required this.id,
    required this.name,
    required this.accentColor,
    required this.formation,
    required this.tacticalStyle,
    required this.starters,
    required this.bench,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String accentColor;
  final String formation;
  final TacticalStyle tacticalStyle;
  final List<String?> starters; // length 11
  final List<String?> bench; // length 7
  final int updatedAt;

  static List<String?> _normalizeList(dynamic raw, int len) {
    final list = raw is List ? raw : const [];
    return List<String?>.generate(len, (i) {
      if (i >= list.length) return null;
      final v = list[i];
      if (v is String && v.isNotEmpty) return v;
      return null;
    });
  }

  factory Squad.fromRow(Map<String, dynamic> row) => Squad(
        id: row['id']?.toString() ?? 'squad-1',
        name: row['name']?.toString() ?? 'فريقي',
        accentColor: row['accent_color']?.toString() ?? '#10B981',
        formation: row['formation']?.toString() ?? '4-3-3',
        tacticalStyle: TacticalStyle.fromCode(row['tactical_style']?.toString()),
        starters: _normalizeList(row['starters'], 11),
        bench: _normalizeList(row['bench'], 7),
        updatedAt: (row['client_updated_at'] is num)
            ? (row['client_updated_at'] as num).toInt()
            : DateTime.now().millisecondsSinceEpoch,
      );

  Map<String, dynamic> toRow(String clubId, {String? authorId}) => {
        'id': id,
        'club_id': clubId,
        'name': name,
        'accent_color': accentColor,
        'formation': formation,
        'tactical_style': tacticalStyle.code,
        'starters': starters,
        'bench': bench,
        if (authorId != null) 'author_id': authorId,
        'client_updated_at': updatedAt,
      };

  Squad copyWith({
    String? id,
    String? name,
    String? accentColor,
    String? formation,
    TacticalStyle? tacticalStyle,
    List<String?>? starters,
    List<String?>? bench,
    int? updatedAt,
  }) =>
      Squad(
        id: id ?? this.id,
        name: name ?? this.name,
        accentColor: accentColor ?? this.accentColor,
        formation: formation ?? this.formation,
        tacticalStyle: tacticalStyle ?? this.tacticalStyle,
        starters: starters ?? List<String?>.from(this.starters),
        bench: bench ?? List<String?>.from(this.bench),
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

class SquadMetrics {
  const SquadMetrics({
    required this.ovr,
    required this.att,
    required this.mid,
    required this.def,
    required this.chemistry,
    required this.filledCount,
  });

  final int ovr;
  final int att;
  final int mid;
  final int def;
  final int chemistry;
  final int filledCount;
}

class MatchEvent {
  const MatchEvent({
    required this.id,
    required this.minute,
    required this.side,
    required this.type,
    required this.text,
    this.primaryPlayerId,
    this.secondaryPlayerId,
  });

  final String id;
  final int minute;
  final String side; // 'home' | 'away' | 'neutral'
  final String type; // kickoff, goal, save, chance, yellow_card, woodwork, halftime, fulltime
  final String text;
  final String? primaryPlayerId;
  final String? secondaryPlayerId;

  factory MatchEvent.fromJson(Map<String, dynamic> json) => MatchEvent(
        id: json['id']?.toString() ?? '',
        minute: (json['minute'] is num) ? (json['minute'] as num).toInt() : 0,
        side: json['side']?.toString() ?? 'neutral',
        type: json['type']?.toString() ?? 'chance',
        text: json['text']?.toString() ?? '',
        primaryPlayerId: json['primaryPlayerId']?.toString(),
        secondaryPlayerId: json['secondaryPlayerId']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'minute': minute,
        'side': side,
        'type': type,
        'text': text,
        if (primaryPlayerId != null) 'primaryPlayerId': primaryPlayerId,
        if (secondaryPlayerId != null) 'secondaryPlayerId': secondaryPlayerId,
      };
}

class TeamMatchStats {
  const TeamMatchStats({
    this.possession = 50,
    this.shots = 0,
    this.shotsOnTarget = 0,
    this.xg = 0,
    this.passes = 0,
    this.tackles = 0,
    this.corners = 0,
    this.yellowCards = 0,
    this.redCards = 0,
  });

  final int possession;
  final int shots;
  final int shotsOnTarget;
  final double xg;
  final int passes;
  final int tackles;
  final int corners;
  final int yellowCards;
  final int redCards;

  factory TeamMatchStats.fromJson(Map<String, dynamic>? json) => TeamMatchStats(
        possession: (json?['possession'] is num) ? (json!['possession'] as num).round() : 50,
        shots: (json?['shots'] is num) ? (json!['shots'] as num).round() : 0,
        shotsOnTarget:
            (json?['shotsOnTarget'] is num) ? (json!['shotsOnTarget'] as num).round() : 0,
        xg: (json?['xg'] is num) ? (json!['xg'] as num).toDouble() : 0,
        passes: (json?['passes'] is num) ? (json!['passes'] as num).round() : 0,
        tackles: (json?['tackles'] is num) ? (json!['tackles'] as num).round() : 0,
        corners: (json?['corners'] is num) ? (json!['corners'] as num).round() : 0,
        yellowCards: (json?['yellowCards'] is num) ? (json!['yellowCards'] as num).round() : 0,
        redCards: (json?['redCards'] is num) ? (json!['redCards'] as num).round() : 0,
      );

  Map<String, dynamic> toJson() => {
        'possession': possession,
        'shots': shots,
        'shotsOnTarget': shotsOnTarget,
        'xg': double.parse(xg.toStringAsFixed(2)),
        'passes': passes,
        'tackles': tackles,
        'corners': corners,
        'yellowCards': yellowCards,
        'redCards': redCards,
      };
}

class MatchRecord {
  const MatchRecord({
    required this.id,
    required this.playedAt,
    required this.homeSquadId,
    required this.awaySquadId,
    required this.homeSquadName,
    required this.awaySquadName,
    required this.homeFormation,
    required this.awayFormation,
    required this.homeScore,
    required this.awayScore,
    this.motmCardId,
    this.motmName,
    this.motmRating,
    required this.homeStats,
    required this.awayStats,
    required this.events,
  });

  final String id;
  final int playedAt;
  final String homeSquadId;
  final String awaySquadId;
  final String homeSquadName;
  final String awaySquadName;
  final String homeFormation;
  final String awayFormation;
  final int homeScore;
  final int awayScore;
  final String? motmCardId;
  final String? motmName;
  final double? motmRating;
  final TeamMatchStats homeStats;
  final TeamMatchStats awayStats;
  final List<MatchEvent> events;

  factory MatchRecord.fromRow(Map<String, dynamic> row) {
    final eventsRaw = row['events'];
    final eventsList = eventsRaw is List
        ? eventsRaw
            .whereType<Map<String, dynamic>>()
            .map(MatchEvent.fromJson)
            .toList()
        : <MatchEvent>[];
    return MatchRecord(
      id: row['id']?.toString() ?? '',
      playedAt: (row['played_at'] is num)
          ? (row['played_at'] as num).toInt()
          : DateTime.now().millisecondsSinceEpoch,
      homeSquadId: row['home_squad_id']?.toString() ?? '',
      awaySquadId: row['away_squad_id']?.toString() ?? '',
      homeSquadName: row['home_squad_name']?.toString() ?? 'الفريق الأول',
      awaySquadName: row['away_squad_name']?.toString() ?? 'الفريق الثاني',
      homeFormation: row['home_formation']?.toString() ?? '4-3-3',
      awayFormation: row['away_formation']?.toString() ?? '4-4-2',
      homeScore: (row['home_score'] is num) ? (row['home_score'] as num).round() : 0,
      awayScore: (row['away_score'] is num) ? (row['away_score'] as num).round() : 0,
      motmCardId: row['motm_card_id']?.toString(),
      motmName: row['motm_name']?.toString(),
      motmRating: (row['motm_rating'] is num) ? (row['motm_rating'] as num).toDouble() : null,
      homeStats: TeamMatchStats.fromJson(
          row['home_stats'] is Map<String, dynamic> ? row['home_stats'] : null),
      awayStats: TeamMatchStats.fromJson(
          row['away_stats'] is Map<String, dynamic> ? row['away_stats'] : null),
      events: eventsList,
    );
  }

  Map<String, dynamic> toRow(String clubId, {String? authorId}) => {
        'id': id,
        'club_id': clubId,
        'played_at': playedAt,
        'home_squad_id': homeSquadId,
        'away_squad_id': awaySquadId,
        'home_squad_name': homeSquadName,
        'away_squad_name': awaySquadName,
        'home_formation': homeFormation,
        'away_formation': awayFormation,
        'home_score': homeScore,
        'away_score': awayScore,
        'motm_card_id': motmCardId,
        'motm_name': motmName,
        'motm_rating': motmRating != null ? double.parse(motmRating!.toStringAsFixed(1)) : null,
        'home_stats': homeStats.toJson(),
        'away_stats': awayStats.toJson(),
        'events': events.take(80).map((e) => e.toJson()).toList(),
        if (authorId != null) 'author_id': authorId,
      };
}

class CloudClub {
  const CloudClub({
    required this.id,
    required this.name,
    this.ownerId,
    required this.ownerName,
    required this.isOpenJoin,
    required this.allowMemberWrites,
  });

  final String id;
  final String name;
  final String? ownerId;
  final String ownerName;
  final bool isOpenJoin;
  final bool allowMemberWrites;

  factory CloudClub.fromRow(Map<String, dynamic> row) => CloudClub(
        id: row['id']?.toString() ?? '',
        name: row['name']?.toString() ?? 'نادي',
        ownerId: row['owner_id']?.toString(),
        ownerName: row['owner_name']?.toString() ?? 'مدرب',
        isOpenJoin: row['is_open_join'] != false,
        allowMemberWrites: row['allow_member_writes'] != false,
      );
}
