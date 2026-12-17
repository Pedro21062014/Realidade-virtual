import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:realidade_virtual/main.dart';

void main() {
  testWidgets('Renders minimalist stereo dual-eye MR view with 3 windows',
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

    // The 3 floating windows appear in both eyes (header + dock)
    expect(find.text('Jogos'), findsWidgets);
    expect(find.text('Navegador'), findsWidgets);
    expect(find.text('Ajustes'), findsWidgets);

    // Toggle to Tic-Tac-Toe inside Games window
    await tester.tap(find.text('Velha').first);
    await tester.pumpAndSettle();
    expect(find.text('Sua vez (X)'), findsNWidgets(2));
  });
}
