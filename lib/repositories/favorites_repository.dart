import 'package:flutter/foundation.dart';

import '../services/api_client.dart';

class FavoritesRepository extends ChangeNotifier {
  FavoritesRepository._();

  static final FavoritesRepository instance = FavoritesRepository._();

  final _api = ApiClient.instance;
  final Set<String> _favoriteBookIds = {};
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Set<String> get favoriteBookIds => Set<String>.unmodifiable(_favoriteBookIds);

  // بيجيب القائمة كل مرة، حتى ما تختلط مفضلة حساب بحساب تاني
  Future<void> initialize() async {
    final response = await _api.get('/home/favorites?per_page=100');
    final ids = {
      for (final f in response.data['data'] as List) '${f['book_id']}',
    };
    final changed = !setEquals(ids, _favoriteBookIds);

    _favoriteBookIds
      ..clear()
      ..addAll(ids);
    _isInitialized = true;
    if (changed) notifyListeners();
  }

  bool isFavorite(String bookId) => _favoriteBookIds.contains(bookId);

  Future<bool> toggleFavorite(String bookId) async {
    if (isFavorite(bookId)) {
      await removeFavorite(bookId);
      return false;
    }

    await _api.post('/home/favorites/$bookId');
    _favoriteBookIds.add(bookId);
    notifyListeners();
    return true;
  }

  Future<void> removeFavorite(String bookId) async {
    await _api.delete('/home/favorites/$bookId');
    _favoriteBookIds.remove(bookId);
    notifyListeners();
  }
}