import 'package:dio/dio.dart';

import '../models/book.dart';
import '../services/api_client.dart';
import 'books_repository.dart';

class ApiBooksRepository implements BooksRepository {
  final ApiClient _apiClient;

  ApiBooksRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  // This path is provisional until the backend confirms its routes.
  static const String booksEndpoint = '/home/books';

  @override
  Future<List<Book>> fetchBooks({
    String? searchQuery,
    String? category,
    BookAvailability? availability,
  }) async {
    final queryParameters = <String, dynamic>{'per_page': 100};

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      queryParameters['search'] = searchQuery.trim();
    }

    if (category != null &&
        category.trim().isNotEmpty &&
        category.toLowerCase() != 'all') {
      queryParameters['category'] = category.trim();
    }

    if (availability != null) {
      queryParameters['status'] = availability.name;
    }

    try {
      final response = await _apiClient.get(
        booksEndpoint,
        queryParameters: queryParameters.isEmpty ? null : queryParameters,
      );

      final responseData = response.data;

      final List<dynamic> rawBooks;

      if (responseData is List) {
        rawBooks = responseData;
      } else if (responseData is Map<String, dynamic> &&
          responseData['data'] is List) {
        rawBooks = responseData['data'] as List<dynamic>;
      } else {
        throw const FormatException('Unexpected books response format.');
      }

      return rawBooks.map((item) {
        if (item is! Map) {
          throw const FormatException('Invalid book item in server response.');
        }

        return Book.fromJson(Map<String, dynamic>.from(item));
      }).toList();
    } on DioException {
      rethrow;
    } on FormatException {
      rethrow;
    }
  }

  @override
  Future<Book> fetchBook(String bookId) async {
    if (bookId.trim().isEmpty) {
      throw ArgumentError('Book ID cannot be empty.');
    }

    try {
      final response = await _apiClient.get(
        '$booksEndpoint/${Uri.encodeComponent(bookId)}',
      );

      final responseData = response.data;

      final rawBook =
          responseData is Map<String, dynamic> && responseData['data'] is Map
          ? responseData['data'] as Map
          : responseData;

      if (rawBook is! Map) {
        throw const FormatException('Unexpected book response format.');
      }

      return Book.fromJson(Map<String, dynamic>.from(rawBook));
    } on DioException {
      rethrow;
    } on FormatException {
      rethrow;
    }
  }
}
