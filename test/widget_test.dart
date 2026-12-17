import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:realidade_virtual/main.dart';

void main() {
  testWidgets('Renders minimalist stereo dual-eye MR view and fullscreen toggle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 880);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RealidadeVirtualApp(isPreviewMode: true));
    await tester.pumpAndSettle();

    // Both eyes should be visible in stereo split-screen mode
    expect(find.text('OLHO ESQ'), findsOneWidget);
    expect(find.text('OLHO DIR'), findsOneWidget);

    // Expand a window to fullscreen via the expand icon
    expect(find.byIcon(Icons.open_in_full_rounded), findsNWidgets(6));
    await tester.tap(find.byIcon(Icons.open_in_full_rounded).at(1));
    await tester.pumpAndSettle();

    // Now only the expanded window is shown in each eye (2 close_fullscreen icons)
    expect(find.byIcon(Icons.close_fullscreen_rounded), findsNWidgets(2));

    // Restore back to the 3-window layout
    await tester.tap(find.byIcon(Icons.close_fullscreen_rounded).first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.open_in_full_rounded), findsNWidgets(6));
  });
}
