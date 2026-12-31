import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';
import '../models/fifa_models.dart';
import '../services/supabase_service.dart';
import 'auth_club_sheet.dart';
import 'card_library_screen.dart';
import 'draft_screen.dart';
import 'match_history_screen.dart';
import 'match_simulator_screen.dart';
import 'squad_builder_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.isDark,
    required this.onToggleTheme,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _clubPrefKey = 'amr_fc_club_id';
  static const _favPrefKey = 'amr_fc_fav_ids';
  static const _uuid = Uuid();

  int _tabIndex = 0;
  String _clubId = SupabaseConfig.defaultClubId;
  bool _loading = true;
  String? _statusMessage;

  List<PlayerCard> _cards = [];
  List<Squad> _squads = [
    Squad(
      id: 'squad-team-1',
      name: 'الفريق الأول',
      accentColor: '#10B981',
      formation: '4-3-3',
      tacticalStyle: TacticalStyle.balanced,
      starters: List.filled(11, null),
      bench: List.filled(7, null),
      updatedAt: 1700000030,
    ),
    Squad(
      id: 'squad-team-2',
      name: 'الفريق الثاني',
      accentColor: '#3B82F6',
      formation: '4-4-2',
      tacticalStyle: TacticalStyle.balanced,
      starters: List.filled(11, null),
      bench: List.filled(7, null),
      updatedAt: 1700000031,
    ),
  ];
  String _activeSquadId = 'squad-team-1';
  List<MatchRecord> _matches = [];
  Set<String> _favIds = {};

  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final svc = SupabaseService.instance;
    final savedClub = prefs.getString(_clubPrefKey);

    try {
      if (svc.isSignedIn) {
        final personal = await svc.createPersonalClubIfMissing();
        final available = await svc.fetchAvailableClubs();
        final canUseSaved =
            savedClub != null && available.any((c) => c.id == savedClub);
        _clubId = canUseSaved ? savedClub : personal.id;
      } else {
        _clubId = savedClub ?? SupabaseConfig.defaultClubId;
      }
    } catch (_) {
      _clubId = savedClub ?? SupabaseConfig.defaultClubId;
    }

    _favIds = (prefs.getStringList(_favPrefKey) ?? []).toSet();
    await _loadClubData(_clubId);
  }

  Future<void> _loadClubData(String clubId) async {
    setState(() {
      _loading = true;
      _statusMessage = null;
    });
    final svc = SupabaseService.instance;
    try {
      await svc.ensureClubMembership(clubId);
      final results = await Future.wait([
        svc.fetchCards(clubId),
        svc.fetchSquads(clubId),
        svc.fetchMatches(clubId),
      ]);
      final fetchedCards = results[0] as List<PlayerCard>;
      final fetchedSquads = results[1] as List<Squad>;
      final fetchedMatches = results[2] as List<MatchRecord>;

      if (mounted) {
        setState(() {
          _cards = fetchedCards;
          if (fetchedSquads.isNotEmpty) {
            _squads = fetchedSquads;
            if (!_squads.any((s) => s.id == _activeSquadId)) {
              _activeSquadId = _squads.first.id;
            }
          }
          _matches = fetchedMatches;
          _loading = false;
        });
      }

      _channel?.unsubscribe();
      _channel = svc.subscribeToClub(clubId, onChange: () => _refreshSilently(clubId));
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _statusMessage = 'وضع محلي (تعذر الاتصال بـ Supabase): $e';
        });
      }
    }
  }

  Future<void> _refreshSilently(String clubId) async {
    try {
      final svc = SupabaseService.instance;
      final results = await Future.wait([
        svc.fetchCards(clubId),
        svc.fetchSquads(clubId),
        svc.fetchMatches(clubId),
      ]);
      if (!mounted) return;
      setState(() {
        _cards = results[0] as List<PlayerCard>;
        final sq = results[1] as List<Squad>;
        if (sq.isNotEmpty) _squads = sq;
        _matches = results[2] as List<MatchRecord>;
      });
    } catch (_) {}
  }

  Future<void> _switchClub(String newClubId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_clubPrefKey, newClubId);
    setState(() => _clubId = newClubId);
    await _loadClubData(newClubId);
  }

  Future<void> _toggleFav(String cardId) async {
    setState(() {
      if (_favIds.contains(cardId)) {
        _favIds.remove(cardId);
      } else {
        _favIds.add(cardId);
      }
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favPrefKey, _favIds.toList());
  }

  Future<void> _saveCard(PlayerCard card) async {
    setState(() {
      final idx = _cards.indexWhere((c) => c.id == card.id);
      if (idx >= 0) {
        _cards[idx] = card;
      } else {
        _cards.insert(0, card);
      }
    });
    await _tryCloud(() => SupabaseService.instance.upsertCard(_clubId, card));
  }

  Future<void> _deleteCard(String cardId) async {
    setState(() => _cards.removeWhere((c) => c.id == cardId));
    await _tryCloud(() => SupabaseService.instance.deleteCard(_clubId, cardId));
  }

  Future<void> _updateSquad(Squad squad) async {
    setState(() {
      final idx = _squads.indexWhere((s) => s.id == squad.id);
      if (idx >= 0) _squads[idx] = squad;
    });
    await _tryCloud(() => SupabaseService.instance.upsertSquad(_clubId, squad));
  }

  Future<void> _createSquad() async {
    final squad = Squad(
      id: 'squad-${_uuid.v4().substring(0, 8)}',
      name: 'فريق ${_squads.length + 1}',
      accentColor: '#10B981',
      formation: '4-3-3',
      tacticalStyle: TacticalStyle.balanced,
      starters: List.filled(11, null),
      bench: List.filled(7, null),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    setState(() {
      _squads.add(squad);
      _activeSquadId = squad.id;
    });
    await _tryCloud(() => SupabaseService.instance.upsertSquad(_clubId, squad));
  }

  Future<void> _saveMatch(MatchRecord match) async {
    setState(() => _matches.insert(0, match));
    await _tryCloud(() => SupabaseService.instance.saveMatch(_clubId, match));
  }

  Future<void> _clearMatches() async {
    setState(() => _matches.clear());
    await _tryCloud(() => SupabaseService.instance.clearMatches(_clubId));
  }

  Future<void> _tryCloud(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            SupabaseService.instance.isSignedIn
                ? 'تعذرت المزامنة: $e'
                : 'سجّل الدخول من أيقونة السحابة بالأعلى لحفظ التغييرات في Supabase.',
          ),
        ),
      );
    }
  }

  void _openAuthSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AuthClubSheet(
        activeClubId: _clubId,
        onClubChanged: _switchClub,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = SupabaseService.instance.isSignedIn;
    final pages = [
      SquadBuilderScreen(
        squads: _squads,
        activeSquadId: _activeSquadId,
        cards: _cards,
        onSelectSquad: (id) => setState(() => _activeSquadId = id),
        onUpdateSquad: _updateSquad,
        onCreateSquad: _createSquad,
      ),
      CardLibraryScreen(
        clubId: _clubId,
        cards: _cards,
        favoriteIds: _favIds,
        onToggleFavorite: _toggleFav,
        onSaveCard: _saveCard,
        onDeleteCard: _deleteCard,
      ),
      DraftScreen(cards: _cards),
      MatchSimulatorScreen(
        squads: _squads,
        cards: _cards,
        onMatchFinished: _saveMatch,
      ),
      MatchHistoryScreen(
        matches: _matches,
        onClearAll: _clearMatches,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.sports_soccer_rounded, color: Color(0xFF10B981)),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تكتيك FC', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                Text(
                  _clubId,
                  style: const TextStyle(fontSize: 11, color: Colors.white60),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: signedIn ? 'متصل بـ Supabase' : 'تسجيل الدخول للمزامنة',
            onPressed: _openAuthSheet,
            icon: Icon(
              signedIn ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              color: signedIn ? const Color(0xFF10B981) : Colors.amber,
            ),
          ),
          IconButton(
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_statusMessage != null)
            Container(
              width: double.infinity,
              color: Colors.amber.withValues(alpha: 0.16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Text(
                _statusMessage!,
                style: const TextStyle(fontSize: 11, color: Colors.amber),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : IndexedStack(index: _tabIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield_rounded), label: 'التشكيلة'),
          NavigationDestination(icon: Icon(Icons.style_outlined), selectedIcon: Icon(Icons.style_rounded), label: 'الكروت'),
          NavigationDestination(icon: Icon(Icons.casino_outlined), selectedIcon: Icon(Icons.casino_rounded), label: 'المسودة'),
          NavigationDestination(icon: Icon(Icons.sports_outlined), selectedIcon: Icon(Icons.sports_rounded), label: 'المحاكي'),
          NavigationDestination(icon: Icon(Icons.history_rounded), label: 'السجل'),
        ],
      ),
    );
  }
}
