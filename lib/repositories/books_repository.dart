import '../models/book.dart';

/// Contract for retrieving books from the library.
///
/// The REST API implementation will be added after
/// the backend endpoints and response fields are confirmed.
abstract class BooksRepository {
  /// Fetch books from the server.
  ///
  /// All filters are optional:
  /// - searchQuery: searches by title, author, or other supported fields.
  /// - category: filters books by category.
  /// - availability: filters by availability status.
  Future<List<Book>> fetchBooks({
    String? searchQuery,
    String? category,
    BookAvailability? availability,
  });

  /// Fetch a single book using its server ID.
  Future<Book> fetchBook(String bookId);
}
