import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'screens/spatial_mr_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const RealidadeVirtualApp());
}

class RealidadeVirtualApp extends StatelessWidget {
  const RealidadeVirtualApp({
    super.key,
    this.isPreviewMode = false,
  });

  final bool isPreviewMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Realidade Virtual MR',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFF00E676),
          tertiary: Color(0xFFB388FF),
        ),
      ),
      home: SpatialMrScreen(isPreviewMode: isPreviewMode),
    );
  }
}
