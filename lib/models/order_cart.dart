import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'book.dart';

class OrderCart {
  OrderCart._();

  static const String _storageKey = 'library_order_cart';

  static final List<Map<String, String>> books = [];

  static SharedPreferences? _preferences;
  static bool _isInitialized = false;

  /// Initialize the local cart when the application starts.

  static Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final preferences = await SharedPreferences.getInstance();
      final savedBooks = preferences.getString(_storageKey);

      debugPrint('CART INIT: saved data = $savedBooks');

      if (savedBooks != null) {
        final decoded = jsonDecode(savedBooks);

        if (decoded is! List) {
          throw const FormatException('Invalid saved cart format');
        }

        final restoredBooks = <Map<String, String>>[];

        for (final item in decoded) {
          if (item is! Map) {
            throw const FormatException('Invalid book in saved cart');
          }

          restoredBooks.add(
            item.map(
              (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
            ),
          );
        }

        books
          ..clear()
          ..addAll(restoredBooks);
      }

      _preferences = preferences;
      _isInitialized = true;

      debugPrint('CART INIT: restored ${books.length} books');
    } catch (error, stackTrace) {
      debugPrint('CART INIT ERROR: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static Future<void> _save() async {
    if (!_isInitialized || _preferences == null) {
      throw StateError(
        'OrderCart must be initialized before modifying the cart.',
      );
    }

    final encoded = jsonEncode(books);
    final saved = await _preferences!.setString(_storageKey, encoded);

    if (!saved) {
      throw Exception('Could not save the cart locally.');
    }
  }

  static String? _getBookKey(Map<String, String> book) {
    final id = book['id']?.trim();

    if (id != null && id.isNotEmpty) {
      return 'id:$id';
    }

    final title = book['title']?.trim().toLowerCase() ?? '';
    final author = book['author']?.trim().toLowerCase() ?? '';

    if (title.isEmpty) return null;

    return 'book:$title|$author';
  }

  /// Convert a Book model to the existing cart storage format.
  static Map<String, String> _bookToMap(Book book) {
    String availabilityText;

    switch (book.availability) {
      case BookAvailability.available:
        availabilityText = 'Available';
      case BookAvailability.borrowed:
        availabilityText = 'Borrowed';
      case BookAvailability.unavailable:
        availabilityText = 'Unavailable';
    }

    return {
      'id': book.id,
      'title': book.title,
      'author': book.author,
      'category': book.category,
      'status': availabilityText,
      'cover': book.cover,
      'price': book.rentalPrice.toStringAsFixed(2),
      'description': book.description,
      'pages': book.pages?.toString() ?? '',
      'publisher': book.publisher ?? '',
      'year': book.publicationYear?.toString() ?? '',
    };
  }

  /// Add a Book model without allowing duplicates.
  static Future<bool> addBookModel(Book book) {
    return addBook(_bookToMap(book));
  }

  /// Add a book using the existing Map format.
  static Future<bool> addBook(Map<String, String> book) async {
    final key = _getBookKey(book);

    if (key == null) return false;

    final exists = books.any((item) => _getBookKey(item) == key);

    if (exists) return false;

    books.add(Map<String, String>.from(book));

    try {
      await _save();

      debugPrint('CART SAVE: ${jsonEncode(books)}');
      debugPrint('CART SAVE CHECK: ${_preferences!.getString(_storageKey)}');

      return true;
    } catch (_) {
      books.removeLast();
      rethrow;
    }
  }

  /// Remove a book by index.
  static Future<void> removeBook(int index) async {
    if (index < 0 || index >= books.length) return;

    final removedBook = books.removeAt(index);

    try {
      await _save();
    } catch (_) {
      books.insert(index, removedBook);
      rethrow;
    }
  }

  static bool containsBook(Map<String, String> book) {
    final key = _getBookKey(book);

    if (key == null) return false;

    return books.any((item) => _getBookKey(item) == key);
  }

  static int get count => books.length;

  static bool get isEmpty => books.isEmpty;

  static bool get isNotEmpty => books.isNotEmpty;

  /// Clear the cart.
  static Future<void> clear() async {
    if (!_isInitialized || _preferences == null) {
      throw StateError('OrderCart is not initialized.');
    }

    final previousBooks = List<Map<String, String>>.from(books);

    books.clear();

    try {
      await _save();
    } catch (_) {
      books.addAll(previousBooks);
      rethrow;
    }
  }
}
