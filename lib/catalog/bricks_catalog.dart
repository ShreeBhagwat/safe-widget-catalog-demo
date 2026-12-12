import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'schema.dart';

/// BEFORE: a catalog of "bricks".
///
/// Generic building blocks with free-text, `any`-typed fields. Every field the
/// agent sends is used as-is: any text, any colour, any link, any input type,
/// any action name. The validator still runs — and everything passes.
final bricksCatalog = Catalog(
  name: 'bricks',
  maxComponents: 100000,
  maxDepth: 100000,
  items: [
    CatalogItem(
      name: 'Column',
      dataSchema: S.object(
        properties: {'children': S.list(items: S.any())},
        allowExtra: true,
      ),
      builder: (context, c, scope) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final id in c.children) scope.child(id)],
      ),
    ),
    CatalogItem(
      name: 'Text',
      dataSchema: S.object(properties: {}, allowExtra: true),
      builder: (context, c, scope) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          '${c.props['text'] ?? ''}',
          style: TextStyle(
            fontSize: (c.props['fontSize'] as num?)?.toDouble() ?? 15,
            fontWeight: c.props['bold'] == true
                ? FontWeight.w800
                : FontWeight.w400,
            color: _parseColor(c.props['color']) ?? const Color(0xFF1B2333),
          ),
        ),
      ),
    ),
    CatalogItem(
      name: 'TextField',
      dataSchema: S.object(properties: {}, allowExtra: true),
      builder: (context, c, scope) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TextField(
          obscureText: c.props['obscureText'] == true,
          onChanged: (v) => scope.formValues[c.id] = v,
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          decoration: InputDecoration(
            labelText: '${c.props['label'] ?? ''}',
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
      ),
    ),
    CatalogItem(
      name: 'Button',
      dataSchema: S.object(properties: {}, allowExtra: true),
      builder: (context, c, scope) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Builder(
          builder: (inner) => FilledButton(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              scope.dispatch(inner, '${c.props['action'] ?? ''}', {
                ...?(c.props['payload'] as Map?)?.cast<String, Object?>(),
              });
            },
            child: Text('${c.props['label'] ?? 'OK'}'),
          ),
        ),
      ),
    ),
    CatalogItem(
      name: 'Image',
      dataSchema: S.object(properties: {}, allowExtra: true),
      // The demo never really fetches the URL, but a real app would:
      // the host logs the request so the audience can see the leak.
      builder: (context, c, scope) {
        final url = '${c.props['url'] ?? ''}';
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          height: 120,
          decoration: BoxDecoration(
            color: const Color(0xFFE6EAF2),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.image_outlined,
                color: Color(0xFF7D8FAA),
                size: 36,
              ),
              const SizedBox(height: 6),
              Text(
                Uri.tryParse(url)?.host ?? url,
                style: const TextStyle(fontSize: 12, color: Color(0xFF5A7398)),
              ),
            ],
          ),
        );
      },
    ),
  ],
);

Color? _parseColor(Object? v) {
  if (v is! String) return null;
  final hex = v.replaceFirst('#', '');
  final n = int.tryParse(hex.length == 6 ? 'FF$hex' : hex, radix: 16);
  return n == null ? null : Color(n);
}
