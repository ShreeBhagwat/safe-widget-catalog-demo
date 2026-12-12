import 'package:material_ui/material_ui.dart';

import '../a2ui/message.dart';
import 'schema.dart';

/// What a catalog widget can ask the host app to do.
abstract class RenderScope {
  /// Builds a child component by id (container widgets only).
  Widget child(String id);

  /// Values typed into input widgets, keyed by component id.
  Map<String, String> get formValues;

  /// Sends an action to the host app. `context` must be inside the phone,
  /// so sheets and snackbars appear there.
  void dispatch(
    BuildContext context,
    String action,
    Map<String, Object?> payload,
  );
}

typedef CatalogBuilder = Widget Function(
  BuildContext context,
  Component component,
  RenderScope scope,
);

class CatalogItem {
  const CatalogItem({
    required this.name,
    required this.dataSchema,
    required this.builder,
  });

  final String name;
  final ObjectSchema dataSchema;
  final CatalogBuilder builder;
}

class Catalog {
  const Catalog({
    required this.name,
    required this.items,
    required this.maxComponents,
    required this.maxDepth,
  });

  final String name;
  final List<CatalogItem> items;

  /// Size limits: "not too big?" from the validate slide.
  final int maxComponents;
  final int maxDepth;

  CatalogItem? operator [](String widget) {
    for (final item in items) {
      if (item.name == widget) return item;
    }
    return null;
  }
}
