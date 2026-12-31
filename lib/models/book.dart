enum BookAvailability { available, borrowed, unavailable }

class Book {
  final String id;
  final String title;
  final String author;
  final String category;
  final String description;
  final String cover;
  final BookAvailability availability;
  final double rentalPrice;
  final int? pages;
  final String? publisher;
  final int? publicationYear;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.category,
    required this.description,
    required this.cover,
    required this.availability,
    required this.rentalPrice,
    this.pages,
    this.publisher,
    this.publicationYear,
  });

  bool get isAvailable => availability == BookAvailability.available;

  factory Book.fromJson(Map<String, dynamic> json) {
    final rawAvailability = (json['status'] ?? json['availability'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

    final availability = switch (rawAvailability) {
      'available' => BookAvailability.available,
      'borrowed' => BookAvailability.borrowed,
      'unavailable' => BookAvailability.unavailable,
      'reserved' => BookAvailability.unavailable,
      _ => throw FormatException('Unknown book availability: $rawAvailability'),
    };

    return Book(
      id: _requiredString(json, 'id'),
      title: _requiredString(json, 'title'),
      author: _requiredString(json, 'author'),
      category: (json['category'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      cover: (json['cover_url'] ?? '').toString(),
      availability: availability,
      rentalPrice: json['rental_price'] == null
          ? 0
          : _parsePrice(json['rental_price']),
      pages: _parseInt(json['pages']),
      publisher: json['publisher']?.toString(),
      publicationYear: _parseInt(json['publication_year']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'category': category,
      'description': description,
      'cover_url': cover,
      'rental_price': rentalPrice,
      'status': availability.name,
      'pages': pages,
      'publisher': publisher,
      'publication_year': publicationYear,
    };
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key]?.toString().trim();

    if (value == null || value.isEmpty) {
      throw FormatException('Missing required book field: $key');
    }

    return value;
  }

  static double _parsePrice(dynamic value) {
    final price = double.tryParse(value?.toString() ?? '');

    if (price == null || !price.isFinite || price < 0) {
      throw const FormatException('Invalid book rental price');
    }

    return price;
  }

  static int? _parseInt(dynamic value) {
    if (value == null) return null;
    return int.tryParse(value.toString());
  }
}
