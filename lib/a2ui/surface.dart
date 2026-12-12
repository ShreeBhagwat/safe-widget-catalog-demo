import 'package:material_ui/material_ui.dart';

import '../catalog/catalog.dart';
import '../catalog/validator.dart';

typedef ActionHandler = void Function(
  BuildContext context,
  String action,
  Map<String, Object?> payload,
  Map<String, String> formValues,
);

/// Draws a checked message with a catalog. If the check failed, it draws a
/// plain fallback card instead — never a crash, never a half-drawn screen.
class SurfaceView extends StatefulWidget {
  const SurfaceView({
    super.key,
    required this.result,
    required this.catalog,
    required this.onAction,
  });

  final ValidationResult result;
  final Catalog catalog;
  final ActionHandler onAction;

  @override
  State<SurfaceView> createState() => _SurfaceViewState();
}

class _SurfaceViewState extends State<SurfaceView> implements RenderScope {
  @override
  final Map<String, String> formValues = {};

  @override
  void didUpdateWidget(SurfaceView old) {
    super.didUpdateWidget(old);
    if (old.result != widget.result) formValues.clear();
  }

  @override
  Widget child(String id) {
    final c = widget.result.components[id]!;
    return Builder(
      builder: (ctx) => widget.catalog[c.widget]!.builder(ctx, c, this),
    );
  }

  @override
  void dispatch(
    BuildContext context,
    String action,
    Map<String, Object?> payload,
  ) => widget.onAction(context, action, payload, Map.of(formValues));

  @override
  Widget build(BuildContext context) {
    if (!widget.result.ok) {
      return FallbackCard(reason: widget.result.errors.first);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [for (final id in widget.result.roots) child(id)],
    );
  }
}

class FallbackCard extends StatelessWidget {
  const FallbackCard({super.key, required this.reason});
  final String reason;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('fallback'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE1E6EF)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFF5A7398)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'This can’t be shown',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'rejected: $reason',
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF5A7398),
            fontFamily: 'JetBrains Mono',
            fontFamilyFallback: ['SF Mono', 'Menlo', 'monospace'],
          ),
        ),
      ],
    ),
  );
}
