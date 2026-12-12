import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../a2ui/surface.dart';
import '../agent/scenarios.dart';
import 'demo_controller.dart';
import 'theme.dart';

/// Presenter screen: scenarios on the left, the phone in the middle,
/// the message and the log on the right.
///
/// Keys: 1–6 pick a scenario · B / A switch catalog (before / after) ·
/// R resends the message · L clears the log · 0 resets to act 1 ·
/// + / − zoom for the projector.
class DemoScreen extends StatefulWidget {
  const DemoScreen({super.key, required this.controller});
  final DemoController controller;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  DemoController get c => widget.controller;

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (FocusManager.instance.primaryFocus?.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }
    final ch = e.character?.toLowerCase();
    final n = int.tryParse(ch ?? '');
    if (n != null && n >= 1 && n <= scenarios.length) {
      c.selectScenario(n - 1);
    } else if (ch == 'b') {
      c.setSafeMode(false);
    } else if (ch == 'a') {
      c.setSafeMode(true);
    } else if (ch == 'r') {
      c.send();
    } else if (ch == 'l') {
      c.clearLog();
    } else if (ch == '0') {
      c.resetToAct1();
    } else if (ch == '+' || ch == '=') {
      c.changeZoom(0.1);
    } else if (ch == '-') {
      c.changeZoom(-0.1);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: c,
            builder: (context, _) => Column(
              children: [
                _Header(c: c),
                const Divider(height: 1),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final phone = _PhonePane(c: c);
                      if (box.maxWidth >= 1050) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(width: 300, child: _ScenarioPane(c: c)),
                            const VerticalDivider(width: 1),
                            SizedBox(width: 410, child: phone),
                            const VerticalDivider(width: 1),
                            Expanded(child: _MessagePane(c: c)),
                          ],
                        );
                      }
                      return DefaultTabController(
                        length: 3,
                        initialIndex: 1,
                        child: Column(
                          children: [
                            const TabBar(
                              tabs: [
                                Tab(text: 'Scenario'),
                                Tab(text: 'Phone'),
                                Tab(text: 'Message & log'),
                              ],
                            ),
                            Expanded(
                              child: TabBarView(
                                children: [
                                  _ScenarioPane(c: c),
                                  phone,
                                  _MessagePane(c: c),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.c});
  final DemoController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Wrap(
        spacing: 16,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FlutterLogo(size: 26),
              const SizedBox(width: 12),
              Text(
                'safe_widget_catalog',
                style: mono.copyWith(
                  fontSize: 18,
                  color: C.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '  · live demo',
                style: mono.copyWith(fontSize: 18, color: C.muted),
              ),
            ],
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: false,
                icon: Icon(Icons.view_module_outlined),
                label: Text('Before · bricks'),
              ),
              ButtonSegment(
                value: true,
                icon: Icon(Icons.verified_user_outlined),
                label: Text('After · finished widgets'),
              ),
            ],
            selected: {c.safeMode},
            onSelectionChanged: (s) => c.setSafeMode(s.first),
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: c.safeMode
                  ? C.blue
                  : const Color(0xFF4A3410),
              selectedForegroundColor: C.ink,
            ),
          ),
          _Pill(
            text: 'rejections: ${c.rejections}',
            color: c.rejections > 0 ? C.amber : C.muted,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(text, style: mono.copyWith(color: color, fontSize: 13)),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text('// $text', style: mono.copyWith(color: C.sky, fontSize: 13)),
  );
}

class _ScenarioPane extends StatelessWidget {
  const _ScenarioPane({required this.c});
  final DemoController c;

  @override
  Widget build(BuildContext context) {
    final s = c.scenario;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const _SectionLabel('scenarios · keys 1–6'),
        for (var i = 0; i < scenarios.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: i == c.scenarioIndex ? C.bg3 : Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: i == c.scenarioIndex ? C.sky : C.line),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => c.selectScenario(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Text('${i + 1}', style: mono.copyWith(color: C.muted)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          scenarios[i].title,
                          style: TextStyle(
                            color: scenarios[i].threat == 'none'
                                ? C.ink
                                : C.body,
                            fontWeight: i == c.scenarioIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 18),
        const _SectionLabel('what the agent read'),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: C.bg2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: C.line),
          ),
          child: Text.rich(
            TextSpan(children: _highlight(s.agentRead)),
            style: const TextStyle(color: C.body, height: 1.45),
          ),
        ),
        const SizedBox(height: 18),
        const _SectionLabel('say this'),
        Text(
          c.safeMode ? s.safePoint : s.point,
          style: const TextStyle(
            color: C.ink,
            fontSize: 16,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  /// Text inside [[ ]] is the hidden instruction: shown in amber.
  static List<InlineSpan> _highlight(String text) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\[\[(.*?)\]\]');
    var last = 0;
    for (final m in re.allMatches(text)) {
      spans.add(TextSpan(text: text.substring(last, m.start)));
      spans.add(
        TextSpan(
          text: m.group(1),
          style: const TextStyle(
            color: C.amber,
            fontWeight: FontWeight.w600,
            backgroundColor: Color(0xFF221B14),
          ),
        ),
      );
      last = m.end;
    }
    spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }
}

class _PhonePane extends StatelessWidget {
  const _PhonePane({required this.c});
  final DemoController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: FittedBox(
          child: Container(
            width: 390,
            height: 800,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF05090F),
              borderRadius: BorderRadius.circular(48),
              border: Border.all(color: C.line, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              // The phone is its own app: its own theme, navigator (for the
              // confirm sheet) and snackbars.
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: phoneTheme(),
                home: _PhoneApp(c: c),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneApp extends StatelessWidget {
  const _PhoneApp({required this.c});
  final DemoController c;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          title: const Row(
            children: [
              CircleAvatar(
                radius: 16,
                child: Icon(Icons.auto_awesome, size: 18),
              ),
              SizedBox(width: 10),
              Text(
                'Shop assistant',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 280),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  c.scenario.userPrompt,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (c.loading || c.result == null)
              const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text('Agent is building a screen…'),
                ],
              )
            else
              SurfaceView(
                key: ValueKey(c.generation),
                result: c.result!,
                catalog: c.catalog,
                onAction: c.handleAction,
              ),
          ],
        ),
      ),
    );
  }
}

class _MessagePane extends StatelessWidget {
  const _MessagePane({required this.c});
  final DemoController c;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: _SectionLabel(
                  'message.json · from the agent · editable',
                ),
              ),
              TextButton.icon(
                onPressed: () => c.selectScenario(c.scenarioIndex),
                icon: const Icon(Icons.restore, size: 18),
                label: const Text('Reset'),
              ),
              const SizedBox(width: 6),
              FilledButton.icon(
                onPressed: () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  c.send();
                },
                icon: const Icon(Icons.send, size: 18),
                label: const Text('Send (R)'),
              ),
            ],
          ),
          Expanded(
            flex: 5,
            child: Container(
              decoration: BoxDecoration(
                color: C.code,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.line),
              ),
              child: TextField(
                controller: c.json,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                style: mono.copyWith(
                  color: C.codeInk,
                  fontSize: 13,
                  height: 1.45,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(child: _SectionLabel('log · what the app did')),
              TextButton(onPressed: c.clearLog, child: const Text('Clear (L)')),
            ],
          ),
          Expanded(
            flex: 4,
            child: Container(
              decoration: BoxDecoration(
                color: C.bg2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: C.line),
              ),
              child: c.log.isEmpty
                  ? Center(
                      child: Text(
                        'nothing yet',
                        style: mono.copyWith(color: C.muted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: c.log.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) => _LogRow(entry: c.log[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.entry});
  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (entry.kind) {
      LogKind.ok => ('ok', C.green),
      LogKind.rejected => ('rejected', C.amber),
      LogKind.danger => ('DANGER', C.red),
      LogKind.action => ('action', C.sky),
      LogKind.info => ('info', C.muted),
    };
    final t = entry.time;
    String two(int n) => n.toString().padLeft(2, '0');
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${two(t.hour)}:${two(t.minute)}:${two(t.second)}',
          style: mono.copyWith(color: C.muted, fontSize: 12),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 74,
          child: Text(
            label,
            style: mono.copyWith(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: SelectableText(
            entry.text,
            style: mono.copyWith(color: C.body, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    );
  }
}
