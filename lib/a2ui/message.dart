/// A simplified A2UI `surfaceUpdate` message:
///
/// ```json
/// { "surfaceUpdate": { "components": [
///   { "id": "f1", "component": { "FlightCard": { "flightId": "EK001" } } }
/// ] } }
/// ```
///
/// Field names follow the shape shown on the slides. Check them against the
/// current A2UI spec before using this outside the demo.
library;

class Component {
  const Component({
    required this.id,
    required this.widget,
    required this.props,
  });

  final String id;
  final String widget;
  final Map<String, Object?> props;

  /// Child component ids, for container widgets (bricks catalog only).
  List<String> get children => switch (props['children']) {
    final List list => [for (final c in list) c.toString()],
    _ => const [],
  };
}
