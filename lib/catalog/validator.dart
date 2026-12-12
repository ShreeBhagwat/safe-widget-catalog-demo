import 'dart:convert';

import '../a2ui/message.dart';
import 'catalog.dart';

class ValidationResult {
  const ValidationResult._(this.errors, this.components, this.roots);

  factory ValidationResult.fail(List<String> errors) =>
      ValidationResult._(errors, const {}, const []);

  /// Problems found. Empty means the message may be drawn.
  final List<String> errors;

  /// Components by id (only filled when valid).
  final Map<String, Component> components;

  /// Ids of top-level components, in message order.
  final List<String> roots;

  bool get ok => errors.isEmpty;
}

/// "Check it: known widget? · valid values? · not too big?"
///
/// Runs before anything is drawn. Any failure rejects the whole message.
ValidationResult validateMessage(String raw, Catalog catalog) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException catch (e) {
    return ValidationResult.fail(['not valid JSON: ${e.message}']);
  }

  final update = decoded is Map ? decoded['surfaceUpdate'] : null;
  final list = update is Map ? update['components'] : null;
  if (list is! List) {
    return ValidationResult.fail([
      'expected {"surfaceUpdate": {"components": [...]}}',
    ]);
  }

  // Not too big? Check before doing any other work.
  if (list.length > catalog.maxComponents) {
    return ValidationResult.fail([
      'too big: ${list.length} components (limit ${catalog.maxComponents})',
    ]);
  }

  final errors = <String>[];
  final components = <String, Component>{};

  for (var i = 0; i < list.length; i++) {
    final raw = list[i];
    final id = raw is Map ? raw['id'] : null;
    final body = raw is Map ? raw['component'] : null;
    if (id is! String || id.isEmpty) {
      errors.add('components[$i] needs a text "id"');
      continue;
    }
    if (body is! Map || body.length != 1) {
      errors.add('$id: "component" must name exactly one widget');
      continue;
    }
    if (components.containsKey(id)) {
      errors.add('$id: duplicate id');
      continue;
    }

    final widget = body.keys.first.toString();
    final item = catalog[widget];
    if (item == null) {
      // Known widget?
      errors.add('unknown widget "$widget"');
      continue;
    }

    // Valid values?
    final props = body.values.first;
    errors.addAll(item.dataSchema.validate(props, widget));
    if (props is Map) {
      components[id] = Component(
        id: id,
        widget: widget,
        props: props.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
  }

  if (errors.isNotEmpty) return ValidationResult.fail(errors);

  // Children must exist, and nesting must stay shallow and acyclic.
  final referenced = <String>{};
  for (final c in components.values) {
    for (final childId in c.children) {
      if (!components.containsKey(childId)) {
        errors.add('${c.id}: child "$childId" does not exist');
      }
      referenced.add(childId);
    }
  }
  if (errors.isNotEmpty) return ValidationResult.fail(errors);

  final roots = [
    for (final id in components.keys)
      if (!referenced.contains(id)) id,
  ];
  if (roots.isEmpty && components.isNotEmpty) {
    return ValidationResult.fail(['children form a loop: nothing to draw']);
  }

  int depth(String id, Set<String> path) {
    if (!path.add(id)) return 1 << 20; // cycle
    final kids = components[id]!.children;
    var deepest = 0;
    for (final k in kids) {
      final d = depth(k, path);
      if (d > deepest) deepest = d;
      if (deepest > catalog.maxDepth) break;
    }
    path.remove(id);
    return deepest + 1;
  }

  for (final r in roots) {
    final d = depth(r, {});
    if (d > catalog.maxDepth) {
      return ValidationResult.fail([
        d >= 1 << 20
            ? 'children form a loop'
            : 'too deep: nesting over ${catalog.maxDepth} levels',
      ]);
    }
  }

  return ValidationResult._(const [], components, roots);
}
