import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:realidade_virtual/main.dart';

void main() {
  testWidgets('Renders stereo dual-eye MR view with 3 floating windows',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 880);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RealidadeVirtualApp(isPreviewMode: true));
    await tester.pumpAndSettle();

    // Both eyes should be visible in stereo split-screen mode
    expect(find.text('MR OS • OLHO ESQ'), findsOneWidget);
    expect(find.text('MR OS • OLHO DIR'), findsOneWidget);

    // The 3 floating windows are duplicated in both eyes (2 instances each)
    expect(find.text('Jogos MR'), findsNWidgets(2));
    expect(find.text('Navegador Web'), findsNWidgets(2));
    expect(find.text('Central MR'), findsNWidgets(2));

    // Toggle to Tic-Tac-Toe inside Games window
    await tester.tap(find.text('Velha').first);
    await tester.pumpAndSettle();
    expect(find.text('Sua vez (X)'), findsNWidgets(2));
  });
}
