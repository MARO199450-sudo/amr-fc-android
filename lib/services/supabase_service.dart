import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';
import '../models/fifa_models.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  final SupabaseClient client = Supabase.instance.client;
  static const _uuid = Uuid();

  User? get currentUser => client.auth.currentUser;
  bool get isSignedIn => currentUser != null;

  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  Future<AuthResponse> signInWithEmail(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<AuthResponse> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) =>
      client.auth.signUp(
        email: email.trim(),
        password: password,
        data: displayName != null && displayName.trim().isNotEmpty
            ? {'display_name': displayName.trim()}
            : null,
      );

  Future<void> signOut() => client.auth.signOut();

  String get currentDisplayName {
    final user = currentUser;
    if (user == null) return 'زائر';
    final meta = user.userMetadata?['display_name']?.toString();
    if (meta != null && meta.trim().isNotEmpty) return meta.trim();
    final email = user.email ?? '';
    return email.contains('@') ? email.split('@').first : 'مدرب';
  }

  /// Ensures the signed-in user owns at least one personal club and returns it.
  /// Admin/existing owners get their existing owned club automatically.
  Future<CloudClub> createPersonalClubIfMissing({String? preferredName}) async {
    final user = currentUser;
    if (user == null) {
      throw Exception('يجب تسجيل الدخول أولاً.');
    }

    final owned = await client
        .from('clubs')
        .select()
        .eq('owner_id', user.id)
        .order('created_at', ascending: true)
        .limit(10);

    final ownedList = (owned as List).whereType<Map<String, dynamic>>().toList();
    if (ownedList.isNotEmpty) {
      final preferred = ownedList.firstWhere(
        (r) => r['id']?.toString() == SupabaseConfig.defaultClubId,
        orElse: () => ownedList.first,
      );
      return CloudClub.fromRow(preferred);
    }

    final shortId = user.id.replaceAll('-', '').substring(0, 8);
    final newClubId = 'team-$shortId';
    final display = currentDisplayName;
    final rawName = (preferredName != null && preferredName.trim().isNotEmpty)
        ? preferredName.trim()
        : 'فريق $display';
    final clubName = rawName.length > 80 ? rawName.substring(0, 80) : rawName;

    final created = await client
        .from('clubs')
        .insert({
          'id': newClubId,
          'name': clubName,
          'owner_id': user.id,
          'owner_name': display,
          'is_open_join': false,
          'allow_member_writes': false,
        })
        .select()
        .single();

    await client.from('club_members').upsert({
      'club_id': newClubId,
      'user_id': user.id,
      'display_name': display,
      'role': 'owner',
    });

    await client.from('squads').upsert([
      {
        'id': 'squad-team-1',
        'club_id': newClubId,
        'name': 'الفريق الأول',
        'accent_color': '#10B981',
        'formation': '4-3-3',
        'tactical_style': 'balanced',
        'starters': List<String?>.filled(11, null),
        'bench': List<String?>.filled(7, null),
        'author_id': user.id,
        'client_updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      {
        'id': 'squad-team-2',
        'club_id': newClubId,
        'name': 'الفريق الثاني',
        'accent_color': '#3B82F6',
        'formation': '4-4-2',
        'tactical_style': 'balanced',
        'starters': List<String?>.filled(11, null),
        'bench': List<String?>.filled(7, null),
        'author_id': user.id,
        'client_updated_at': DateTime.now().millisecondsSinceEpoch + 1,
      },
    ], onConflict: 'club_id,id');

    return CloudClub.fromRow(created);
  }

  /// Returns clubs owned by the current user plus the default shared card club (`AMR`).
  Future<List<CloudClub>> fetchAvailableClubs() async {
    final user = currentUser;
    final map = <String, CloudClub>{};

    if (user != null) {
      final owned = await client
          .from('clubs')
          .select()
          .eq('owner_id', user.id)
          .order('created_at', ascending: true);
      for (final row in (owned as List).whereType<Map<String, dynamic>>()) {
        final c = CloudClub.fromRow(row);
        map[c.id] = c;
      }
    }

    final shared = await client
        .from('clubs')
        .select()
        .eq('is_open_join', true)
        .order('id', ascending: true)
        .limit(20);
    for (final row in (shared as List).whereType<Map<String, dynamic>>()) {
      final c = CloudClub.fromRow(row);
      map.putIfAbsent(c.id, () => c);
    }

    return map.values.toList();
  }

  /// Ensures the signed-in user has a membership row in an open club (or creates it).
  Future<CloudClub> ensureClubMembership(String clubId) async {
    final cleanId = clubId.trim().isEmpty ? SupabaseConfig.defaultClubId : clubId.trim();
    final existing =
        await client.from('clubs').select().eq('id', cleanId).maybeSingle();

    final user = currentUser;
    if (existing == null) {
      if (user == null) {
        return CloudClub(
          id: cleanId,
          name: 'دوري Amr FC المشترك',
          ownerName: 'Amr FC',
          isOpenJoin: true,
          allowMemberWrites: true,
        );
      }
      final created = await client
          .from('clubs')
          .insert({
            'id': cleanId,
            'name': cleanId == SupabaseConfig.defaultClubId
                ? 'دوري Amr FC المشترك'
                : 'نادي $cleanId',
            'owner_id': user.id,
            'owner_name': currentDisplayName,
            'is_open_join': true,
            'allow_member_writes': true,
          })
          .select()
          .single();

      await client.from('club_members').upsert({
        'club_id': cleanId,
        'user_id': user.id,
        'display_name': currentDisplayName,
        'role': 'owner',
      });
      return CloudClub.fromRow(created);
    }

    final club = CloudClub.fromRow(existing);
    if (user != null) {
      final member = await client
          .from('club_members')
          .select()
          .eq('club_id', cleanId)
          .eq('user_id', user.id)
          .maybeSingle();
      if (member == null && (club.isOpenJoin || club.ownerId == user.id)) {
        await client.from('club_members').upsert({
          'club_id': cleanId,
          'user_id': user.id,
          'display_name': currentDisplayName,
          'role': club.ownerId == user.id ? 'owner' : 'member',
        });
      }
    }
    return club;
  }

  // ---- Cards ----

  Future<List<PlayerCard>> fetchCards(String clubId) async {
    final rows = await client
        .from('player_cards')
        .select()
        .eq('club_id', clubId)
        .order('client_created_at', ascending: false);
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(PlayerCard.fromRow)
        .toList();
  }

  Future<void> upsertCard(String clubId, PlayerCard card) async {
    await client.from('player_cards').upsert(
          card.toRow(clubId, authorId: currentUser?.id),
          onConflict: 'club_id,id',
        );
  }

  Future<void> deleteCard(String clubId, String cardId) async {
    await client
        .from('player_cards')
        .delete()
        .eq('club_id', clubId)
        .eq('id', cardId);
  }

  Future<String> uploadCardImage(
    String clubId,
    Uint8List bytes, {
    String ext = 'jpg',
  }) async {
    final path = '$clubId/${_uuid.v4()}.$ext';
    await client.storage.from(SupabaseConfig.cardImagesBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: ext == 'png'
                ? 'image/png'
                : ext == 'webp'
                    ? 'image/webp'
                    : 'image/jpeg',
            upsert: true,
          ),
        );
    return client.storage.from(SupabaseConfig.cardImagesBucket).getPublicUrl(path);
  }

  // ---- Squads ----

  Future<List<Squad>> fetchSquads(String clubId) async {
    final rows = await client
        .from('squads')
        .select()
        .eq('club_id', clubId)
        .order('id', ascending: true);
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(Squad.fromRow)
        .toList();
  }

  Future<void> upsertSquad(String clubId, Squad squad) async {
    await client.from('squads').upsert(
          squad.toRow(clubId, authorId: currentUser?.id),
          onConflict: 'club_id,id',
        );
  }

  Future<void> deleteSquad(String clubId, String squadId) async {
    await client
        .from('squads')
        .delete()
        .eq('club_id', clubId)
        .eq('id', squadId);
  }

  // ---- Matches ----

  Future<List<MatchRecord>> fetchMatches(String clubId) async {
    final rows = await client
        .from('matches')
        .select()
        .eq('club_id', clubId)
        .order('played_at', ascending: false)
        .limit(50);
    return (rows as List)
        .whereType<Map<String, dynamic>>()
        .map(MatchRecord.fromRow)
        .toList();
  }

  Future<void> saveMatch(String clubId, MatchRecord match) async {
    await client.from('matches').upsert(
          match.toRow(clubId, authorId: currentUser?.id),
          onConflict: 'club_id,id',
        );
  }

  Future<void> clearMatches(String clubId) async {
    await client.from('matches').delete().eq('club_id', clubId);
  }

  // ---- Realtime Subscriptions ----

  RealtimeChannel subscribeToClub(
    String clubId, {
    required void Function() onChange,
  }) {
    final channel = client.channel('club:$clubId');
    for (final table in ['player_cards', 'squads', 'matches']) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'club_id',
          value: clubId,
        ),
        callback: (_) => onChange(),
      );
    }
    channel.subscribe();
    return channel;
  }
}
