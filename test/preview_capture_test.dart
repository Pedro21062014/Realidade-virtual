import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:realidade_virtual/main.dart';

Future<void> _loadRealFonts() async {
  const fontDir = '/opt/flutter/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  final robotoFiles = [
    '$fontDir/Roboto-Regular.ttf',
    '$fontDir/Roboto-Medium.ttf',
    '$fontDir/Roboto-Bold.ttf',
  ];
  for (final path in robotoFiles) {
    final file = File(path);
    if (file.existsSync()) {
      final bytes = file.readAsBytesSync();
      roboto.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
  }
  await roboto.load();

  final iconsFile = File('$fontDir/MaterialIcons-Regular.otf');
  if (iconsFile.existsSync()) {
    final bytes = iconsFile.readAsBytesSync();
    final iconsLoader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconsLoader.load();
  }
}

void main() {
  final shouldCapture = Platform.environment['CAPTURE_PREVIEW'] == 'true';

  testWidgets(
    'Capture HD stereo MR screenshots (3-window and fullscreen)',
    (WidgetTester tester) async {
      await _loadRealFonts();

      tester.view.physicalSize = const Size(1920, 880);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const RealidadeVirtualApp(isPreviewMode: true),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(RealidadeVirtualApp),
        matchesGoldenFile('goldens/app_preview_v3_grid.png'),
      );

      // Tap expand on the center Browser window
      await tester.tap(find.byIcon(Icons.open_in_full_rounded).at(1));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(RealidadeVirtualApp),
        matchesGoldenFile('goldens/app_preview_v3_fullscreen.png'),
      );
    },
    skip: !shouldCapture,
  );
}
