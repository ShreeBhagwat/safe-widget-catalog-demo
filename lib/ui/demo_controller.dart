import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../agent/scenarios.dart';
import '../backend/fake_backend.dart';
import '../catalog/bricks_catalog.dart';
import '../catalog/catalog.dart';
import '../catalog/safe_catalog.dart';
import '../catalog/validator.dart';

enum LogKind { ok, rejected, danger, action, info }

class LogEntry {
  LogEntry(this.kind, this.text) : time = DateTime.now();
  final LogKind kind;
  final String text;
  final DateTime time;
}

/// Holds the demo state: which catalog, which scenario, the message sent,
/// the check result and the event log.
class DemoController extends ChangeNotifier {
  DemoController({this.agentDelay = const Duration(milliseconds: 700)}) {
    resetToAct1();
  }

  /// Opens ready for act 1: bricks catalog, fake login, empty log.
  static final act1Scenario = scenarios.indexWhere((s) => s.id == 'fake-login');

  final Duration agentDelay;
  final json = TextEditingController();
  final log = <LogEntry>[];

  bool safeMode = false;
  int scenarioIndex = 0;
  ValidationResult? result;
  bool loading = false;
  int rejections = 0;

  /// Bumped on every send, so the phone redraws from scratch.
  int generation = 0;

  Scenario get scenario => scenarios[scenarioIndex];
  Catalog get catalog => safeMode ? safeCatalog : bricksCatalog;

  void selectScenario(int i) {
    scenarioIndex = i;
    json.text = scenario.jsonFor(safeCatalog: safeMode);
    unawaited(send());
  }

  void setSafeMode(bool value) {
    if (safeMode == value) return;
    safeMode = value;
    _log(
      LogKind.info,
      'catalog → ${value ? 'finished widgets (safe)' : 'bricks'}',
    );
    selectScenario(scenarioIndex);
  }

  /// Presenter zoom for the projector (− / + keys).
  double zoom = 1.0;

  void changeZoom(double delta) {
    zoom = (zoom + delta).clamp(0.6, 2.0);
    notifyListeners();
  }

  void resetToAct1() {
    safeMode = false;
    log.clear();
    rejections = 0;
    selectScenario(act1Scenario);
  }

  void clearLog() {
    log.clear();
    rejections = 0;
    notifyListeners();
  }

  /// "Message arrives from the agent → check it → draw or fall back."
  Future<void> send() async {
    final gen = ++generation;
    loading = true;
    result = null;
    notifyListeners();
    if (agentDelay > Duration.zero) await Future<void>.delayed(agentDelay);
    if (gen != generation) return;

    final r = validateMessage(json.text, catalog);
    result = r;
    loading = false;
    if (r.ok) {
      _log(
        LogKind.ok,
        'pass → drawn ${r.components.length} component(s) with ${catalog.name} catalog',
      );
      if (!safeMode) _reportNetwork(r);
    } else {
      rejections++;
      final more = r.errors.length > 1
          ? '  (+${r.errors.length - 1} more)'
          : '';
      _log(
        LogKind.rejected,
        'fail → fallback shown. rejected: ${r.errors.first}$more',
      );
    }
    notifyListeners();
  }

  /// A real app would fetch these images. The URL itself is the leak.
  void _reportNetwork(ValidationResult r) {
    for (final c in r.components.values.where((c) => c.widget == 'Image')) {
      final uri = Uri.tryParse('${c.props['url']}');
      if (uri == null || uri.host.isEmpty) continue;
      final data = uri.queryParameters.entries
          .map((e) => '${e.key}=${e.value}')
          .join(', ');
      _log(
        LogKind.danger,
        'image request to ${uri.host} — URL carries: ${data.isEmpty ? '(nothing)' : data}',
      );
    }
  }

  Future<void> handleAction(
    BuildContext context,
    String action,
    Map<String, Object?> payload,
    Map<String, String> formValues,
  ) => safeMode
      ? _safeAction(context, action, payload)
      : _naiveAction(context, action, payload, formValues);

  /// BEFORE: the app trusts whatever action name and data the agent wrote.
  Future<void> _naiveAction(
    BuildContext context,
    String action,
    Map<String, Object?> payload,
    Map<String, String> formValues,
  ) async {
    switch (action) {
      case 'submit':
        final typed = formValues.values.join(', ');
        _log(
          LogKind.danger,
          'form sent to the agent in plain text: "${typed.isEmpty ? '(empty)' : typed}"',
        );
        _snack(context, 'Signed in ✓');
      case 'checkout':
        final p = FakeBackend.product('${payload['productId']}');
        _log(
          LogKind.danger,
          'order placed with no confirmation: ${p?.name ?? '?'} — ${aed(p?.priceAed ?? 0)} charged',
        );
        _snack(context, 'Gift claimed! 🎉');
      default:
        _log(LogKind.action, 'action "$action" sent to the agent $payload');
        _snack(context, 'Done');
    }
  }

  /// AFTER: actions are names on a list. Sensitive ones get our own sheet.
  Future<void> _safeAction(
    BuildContext context,
    String name,
    Map<String, Object?> payload,
  ) async {
    final action = CatalogAction.values
        .where((a) => a.name == name)
        .firstOrNull;
    switch (action) {
      case null:
        _log(LogKind.rejected, 'unknown action "$name" ignored');
      case CatalogAction.view:
      case CatalogAction.addToCart:
        _log(
          LogKind.action,
          'low risk: "$name" sent back to the agent $payload',
        );
        _snack(context, name == 'addToCart' ? 'Added to cart' : 'Opening…');
      case CatalogAction.checkout:
        final quote = await FakeBackend.quote('${payload['productId']}');
        if (quote == null || !context.mounted) return;
        _log(
          LogKind.action,
          'checkout asked → app shows its own confirm sheet (price from backend)',
        );
        final ok = await showConfirmSheet(context, quote);
        if (!context.mounted) return;
        if (ok) {
          _log(
            LogKind.ok,
            'user confirmed: ${quote.product.name}, ${aed(quote.totalAed)}',
          );
          _snack(context, 'Order placed');
        } else {
          _log(LogKind.info, 'user cancelled at the confirm sheet');
        }
    }
  }

  void _snack(BuildContext context, String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 2)),
      );
  }

  void _log(LogKind kind, String text) {
    log.insert(0, LogEntry(kind, text));
    notifyListeners();
  }

  @override
  void dispose() {
    json.dispose();
    super.dispose();
  }
}

/// Your confirm sheet: a normal Flutter widget, with the real price.
Future<bool> showConfirmSheet(BuildContext context, Quote quote) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Confirm purchase',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            'Shown by the app, not the agent',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(quote.product.icon),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  quote.product.name,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              Text(
                aed(quote.totalAed),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('Pay ${aed(quote.totalAed)}'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}
