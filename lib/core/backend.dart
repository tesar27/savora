import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Backend extends ChangeNotifier {
  static final instance = Backend();
  SupabaseClient get db => Supabase.instance.client;
  List<Map<String, dynamic>> venues = [], bookings = [], loyalty = [];
  Set<String> favorites = {};
  String city = 'Almaty';
  String? error;
  bool loading = true;
  User? get user => db.auth.currentUser;

  String? owner;
  String name = '';
  Map<String, dynamic>? membership;
  Future<void> choose(String value) async {
    if (user != null) {
      await db.from('profiles').upsert({'user_id': user!.id, 'city': value});
    }
    city = value;
    notifyListeners();
  }

  int _generation = 0;
  Future<void> load() async {
    final generation = ++_generation;
    final uid = user?.id;
    loading = true;
    error = null;
    if (owner != uid) {
      owner = uid;
      name = "";
      membership = null;
      city = "Almaty";
      favorites = {};
      bookings = [];
      loyalty = [];
    }
    notifyListeners();
    try {
      final nextVenues = List<Map<String, dynamic>>.from(
        await db.from('venues').select('*,deals(*)').order('added_at'),
      );
      Set<String> nextFavorites = {};
      List<Map<String, dynamic>> nextBookings = [], nextLoyalty = [];
      String? nextCity;
      String nextName = '';
      Map<String, dynamic>? plan;
      if (uid != null) {
        nextLoyalty = List<Map<String, dynamic>>.from(
          await db
              .from('loyalty_cards')
              .select('*,venues(name)')
              .eq('user_id', uid),
        );
        final f = await db
            .from('favorites')
            .select('venue_id')
            .eq('user_id', uid);
        nextFavorites = f.map((r) => r['venue_id'] as String).toSet();
        nextBookings = List<Map<String, dynamic>>.from(
          await db
              .from('bookings')
              .select('*,deals(*,venues(*))')
              .eq('user_id', uid)
              .order('created_at', ascending: false),
        );
        final profile = await db
            .from('profiles')
            .select()
            .eq('user_id', uid)
            .maybeSingle();
        plan = await db
            .from('memberships')
            .select()
            .eq('user_id', uid)
            .maybeSingle();
        nextName = profile?['display_name'] ?? '';
        nextCity = profile?['city'] as String?;
      }
      if (generation != _generation || user?.id != uid) return;
      name = nextName;
      membership = plan;
      venues = nextVenues;
      favorites = nextFavorites;
      bookings = nextBookings;
      loyalty = nextLoyalty;
      if (nextCity != null) city = nextCity;
    } catch (e) {
      if (generation != _generation) return;
      error = 'Could not load your data. Check your connection and retry.';
    }
    if (generation != _generation) return;
    loading = false;
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    final uid = user!.id;
    if (favorites.contains(id)) {
      await db.from('favorites').delete().eq('user_id', uid).eq('venue_id', id);
    } else {
      await db.from('favorites').insert({'user_id': uid, 'venue_id': id});
    }
    await load();
  }

  Future<void> book(String deal, DateTime slot) async {
    await db.from('bookings').insert({
      'user_id': user!.id,
      'deal_id': deal,
      'slot_at': slot.toUtc().toIso8601String(),
    });
    await load();
  }

  Future<void> transition(String id, String status) async {
    await db
        .from('bookings')
        .update({'status': status})
        .eq('id', id)
        .eq('user_id', user!.id);
    await load();
  }
}
