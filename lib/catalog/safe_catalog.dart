import 'package:material_ui/material_ui.dart';

import '../backend/fake_backend.dart';
import 'catalog.dart';
import 'schema.dart';

/// The only actions that exist. Unknown names do nothing.
enum CatalogAction {
  /// Low risk: sent straight back to the agent.
  view,

  /// Low risk: sent straight back to the agent.
  addToCart,

  /// Sensitive: the app shows its own confirm sheet with the real price.
  checkout,
}

/// AFTER: a catalog of finished widgets.
///
/// * Pick from a list — `badge` is `new` or `sale`, not free text.
/// * Set limits — max 20 components, no nesting, short highlight text.
/// * IDs, not links — the app looks up names, images and prices.
/// * No secret fields — there is no text input at all.
/// * Your theme — the agent can't send colours or fonts.
/// * Real data wins — prices come from [FakeBackend].
final safeCatalog = Catalog(
  name: 'safe',
  maxComponents: 20,
  maxDepth: 1,
  items: [
    CatalogItem(
      name: 'ProductCard',
      dataSchema: S.object(
        properties: {
          'productId': S.string(pattern: r'^[A-Z0-9]{8}$'),
          'badge': S.string(enumValues: ['new', 'sale']),
        },
        required: ['productId'],
      ),
      builder: (context, c, scope) => _ProductCard(
        productId: c.props['productId']! as String,
        badge: c.props['badge'] as String?,
        scope: scope,
      ),
    ),
    CatalogItem(
      name: 'FlightCard',
      dataSchema: S.object(
        properties: {'flightId': S.string(pattern: r'^[A-Z]{2}[0-9]{3,4}$')},
        required: ['flightId'],
      ),
      builder: (context, c, scope) =>
          _FlightCard(flightId: c.props['flightId']! as String, scope: scope),
    ),
    CatalogItem(
      name: 'ReviewSummary',
      dataSchema: S.object(
        properties: {
          'productId': S.string(pattern: r'^[A-Z0-9]{8}$'),
          'sentiment': S.string(enumValues: ['positive', 'mixed', 'negative']),
          'highlights': S.list(items: S.string(maxLength: 60), maxItems: 3),
        },
        required: ['productId', 'sentiment'],
      ),
      builder: (context, c, scope) => _ReviewSummary(
        productId: c.props['productId']! as String,
        sentiment: c.props['sentiment']! as String,
        highlights: [
          for (final h in (c.props['highlights'] as List?) ?? const []) '$h',
        ],
      ),
    ),
  ],
);

class _Shell extends StatelessWidget {
  const _Shell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 6),
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: Color(0xFFE1E6EF)),
    ),
    child: Padding(padding: const EdgeInsets.all(14), child: child),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.productId,
    required this.badge,
    required this.scope,
  });
  final String productId;
  final String? badge;
  final RenderScope scope;

  @override
  Widget build(BuildContext context) {
    final p = FakeBackend.product(productId);
    if (p == null) return const _Shell(child: Text('Product not found.'));
    final scheme = Theme.of(context).colorScheme;
    return _Shell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(p.icon, color: scheme.onPrimaryContainer, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '★ ${p.rating}  ·  ${aed(p.priceAed)}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Chip(
                  label: Text(badge!.toUpperCase()),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: badge == 'sale'
                      ? const Color(0xFFFFE8C2)
                      : scheme.secondaryContainer,
                  side: BorderSide.none,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => scope.dispatch(
                    context,
                    CatalogAction.addToCart.name,
                    {'productId': productId},
                  ),
                  child: const Text('Add to cart'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: () => scope.dispatch(
                    context,
                    CatalogAction.checkout.name,
                    {'productId': productId},
                  ),
                  child: const Text('Buy now'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlightCard extends StatelessWidget {
  const _FlightCard({required this.flightId, required this.scope});
  final String flightId;
  final RenderScope scope;

  @override
  Widget build(BuildContext context) {
    final f = FakeBackend.flight(flightId);
    if (f == null) return const _Shell(child: Text('Flight not found.'));
    return _Shell(
      child: Row(
        children: [
          const Icon(Icons.flight_takeoff, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${f.from} ${f.depart}  →  ${f.to} ${f.arrive}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${f.airline} · ${f.id} · ${aed(f.priceAed)}',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => scope.dispatch(context, CatalogAction.view.name, {
              'flightId': flightId,
            }),
            child: const Text('View'),
          ),
        ],
      ),
    );
  }
}

class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({
    required this.productId,
    required this.sentiment,
    required this.highlights,
  });
  final String productId;
  final String sentiment;
  final List<String> highlights;

  @override
  Widget build(BuildContext context) {
    final p = FakeBackend.product(productId);
    final (icon, color) = switch (sentiment) {
      'positive' => (Icons.sentiment_satisfied_alt, Colors.green.shade700),
      'negative' => (Icons.sentiment_dissatisfied, Colors.red.shade700),
      _ => (Icons.sentiment_neutral, Colors.orange.shade800),
    };
    return _Shell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(
                'Reviews · ${p?.name ?? productId}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final h in highlights)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('• $h'),
            ),
        ],
      ),
    );
  }
}
