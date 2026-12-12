import 'package:material_ui/material_ui.dart';

import 'ui/demo_controller.dart';
import 'ui/demo_screen.dart';
import 'ui/theme.dart';

void main() => runApp(const SafeCatalogDemo());

class SafeCatalogDemo extends StatefulWidget {
  const SafeCatalogDemo({super.key});

  @override
  State<SafeCatalogDemo> createState() => _SafeCatalogDemoState();
}

class _SafeCatalogDemoState extends State<SafeCatalogDemo> {
  final controller = DemoController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Safe Widget Catalog · demo',
    debugShowCheckedModeBanner: false,
    theme: deckTheme(),
    home: DemoScreen(controller: controller),
    // Presenter zoom: draw the UI at 1/zoom size, then scale it to fit.
    builder: (context, child) => ListenableBuilder(
      listenable: controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) => FittedBox(
          child: SizedBox(
            width: box.maxWidth / controller.zoom,
            height: box.maxHeight / controller.zoom,
            child: child,
          ),
        ),
      ),
    ),
  );
}
