/// A tiny schema DSL, shaped like the `S.object(...)` style used in the talk.
///
/// It is deliberately small: enough to show the six schema rules
/// (pick from a list, set limits, IDs not links, no secret fields, ...)
/// without depending on a specific GenUI package version.
library;

abstract class Schema {
  const Schema();

  /// Returns a list of human-readable problems. Empty means valid.
  List<String> validate(Object? value, String path);
}

/// Factory helpers: `S.string(...)`, `S.object(...)`, ...
abstract final class S {
  static StringSchema string({
    String? pattern,
    List<String>? enumValues,
    int? maxLength,
  }) => StringSchema(
    pattern: pattern,
    enumValues: enumValues,
    maxLength: maxLength,
  );

  static IntSchema integer({int? min, int? max}) =>
      IntSchema(min: min, max: max);

  static BoolSchema boolean() => const BoolSchema();

  static ListSchema list({required Schema items, int? maxItems}) =>
      ListSchema(items: items, maxItems: maxItems);

  static AnySchema any() => const AnySchema();

  static ObjectSchema object({
    required Map<String, Schema> properties,
    List<String> required = const [],
    bool allowExtra = false,
  }) => ObjectSchema(
    properties: properties,
    required: required,
    allowExtra: allowExtra,
  );
}

class AnySchema extends Schema {
  const AnySchema();
  @override
  List<String> validate(Object? value, String path) => const [];
}

class BoolSchema extends Schema {
  const BoolSchema();
  @override
  List<String> validate(Object? value, String path) =>
      value is bool ? const [] : ['$path must be true or false'];
}

class IntSchema extends Schema {
  const IntSchema({this.min, this.max});
  final int? min;
  final int? max;

  @override
  List<String> validate(Object? value, String path) {
    if (value is! int) return ['$path must be a whole number'];
    if (min != null && value < min!) return ['$path must be ≥ $min'];
    if (max != null && value > max!) return ['$path must be ≤ $max'];
    return const [];
  }
}

class StringSchema extends Schema {
  const StringSchema({this.pattern, this.enumValues, this.maxLength});
  final String? pattern;
  final List<String>? enumValues;
  final int? maxLength;

  @override
  List<String> validate(Object? value, String path) {
    if (value is! String) return ['$path must be text'];
    if (enumValues != null && !enumValues!.contains(value)) {
      return [
        '$path "${_short(value)}" must be one of: ${enumValues!.join(', ')}',
      ];
    }
    if (maxLength != null && value.length > maxLength!) {
      return ['$path is too long (${value.length} > $maxLength chars)'];
    }
    if (pattern != null && !RegExp(pattern!).hasMatch(value)) {
      return ['$path "${_short(value)}" does not match $pattern'];
    }
    return const [];
  }
}

class ListSchema extends Schema {
  const ListSchema({required this.items, this.maxItems});
  final Schema items;
  final int? maxItems;

  @override
  List<String> validate(Object? value, String path) {
    if (value is! List) return ['$path must be a list'];
    if (maxItems != null && value.length > maxItems!) {
      return ['$path has too many items (${value.length} > $maxItems)'];
    }
    return [
      for (var i = 0; i < value.length; i++)
        ...items.validate(value[i], '$path[$i]'),
    ];
  }
}

class ObjectSchema extends Schema {
  const ObjectSchema({
    required this.properties,
    this.required = const [],
    this.allowExtra = false,
  });
  final Map<String, Schema> properties;
  final List<String> required;

  /// `false` = unknown fields are rejected. Safe catalogs keep this off.
  final bool allowExtra;

  @override
  List<String> validate(Object? value, String path) {
    if (value is! Map) return ['$path must be an object'];
    final errors = <String>[];
    for (final key in required) {
      if (!value.containsKey(key)) errors.add('$path.$key is required');
    }
    for (final entry in value.entries) {
      final key = entry.key.toString();
      final schema = properties[key];
      if (schema == null) {
        if (!allowExtra) errors.add('$path.$key is not an allowed field');
        continue;
      }
      errors.addAll(schema.validate(entry.value, '$path.$key'));
    }
    return errors;
  }
}

String _short(String s) => s.length <= 40 ? s : '${s.substring(0, 37)}…';
