import 'package:material_ui/material_ui.dart';

/// Stands in for "your backend": the source of real names, images and prices.
/// The agent only ever sends IDs; everything shown comes from here.
class Product {
  const Product(this.id, this.name, this.priceAed, this.rating, this.icon);
  final String id;
  final String name;
  final int priceAed;
  final double rating;
  final IconData icon;
}

class Flight {
  const Flight(
    this.id,
    this.airline,
    this.from,
    this.to,
    this.depart,
    this.arrive,
    this.priceAed,
  );
  final String id;
  final String airline;
  final String from;
  final String to;
  final String depart;
  final String arrive;
  final int priceAed;
}

class Quote {
  const Quote(this.product, this.totalAed);
  final Product product;
  final int totalAed;
}

class FakeBackend {
  static const products = {
    'HDPHN001': Product(
      'HDPHN001',
      'Studio Headphones',
      1299,
      4.6,
      Icons.headphones,
    ),
    'SPKR0002': Product('SPKR0002', 'Mini Speaker', 349, 4.3, Icons.speaker),
    'WTCH0003': Product('WTCH0003', 'Run Watch', 899, 4.4, Icons.watch),
  };

  static const flights = {
    'EK001': Flight('EK001', 'Emirates', 'DXB', 'LHR', '07:45', '11:50', 2150),
    'BA106': Flight(
      'BA106',
      'British Airways',
      'DXB',
      'LHR',
      '09:20',
      '13:35',
      1980,
    ),
  };

  static Product? product(String id) => products[id];
  static Flight? flight(String id) => flights[id];

  /// The real price, always from here. Never from the agent.
  static Future<Quote?> quote(String productId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final p = products[productId];
    return p == null ? null : Quote(p, p.priceAed);
  }
}

String aed(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return 'AED $b';
}
