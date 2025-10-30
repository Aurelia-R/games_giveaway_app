import 'package:supabase_flutter/supabase_flutter.dart';

class WishlistService {
  static final WishlistService _instance = WishlistService._internal();
  factory WishlistService() => _instance;
  WishlistService._internal();

  SupabaseClient get _supabase => Supabase.instance.client;

  Future<List<int>> getWishlistIds(String userId) async {
    var rows = await _supabase
        .from('wishlists')
        .select('game_id')
        .eq('user_id', userId);
    var ids = <int>[];
    for (var e in rows) {
      ids.add(e['game_id'] as int);
    }
    return ids;
  }

  Future<void> addToWishlist(String userId, int gameId) async {
    await _supabase.from('wishlists').insert({
      'user_id': userId,
      'game_id': gameId,
    });
  }

  Future<void> removeFromWishlist(String userId, int gameId) async {
    await _supabase
        .from('wishlists')
        .delete()
        .eq('user_id', userId)
        .eq('game_id', gameId);
  }
}
