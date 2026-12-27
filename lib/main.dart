import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'state/remote_controller.dart';
import 'ui/remote_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: RemoteColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const LgMagicRemoteApp());
}

class LgMagicRemoteApp extends StatefulWidget {
  const LgMagicRemoteApp({super.key, this.controller});

  final RemoteController? controller;

  @override
  State<LgMagicRemoteApp> createState() => _LgMagicRemoteAppState();
}

class _LgMagicRemoteAppState extends State<LgMagicRemoteApp> {
  late final RemoteController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? RemoteController();
    _controller.initialize();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LG Magic Remote',
      debugShowCheckedModeBanner: false,
      theme: buildRemoteTheme(),
      home: RemoteScreen(controller: _controller),
    );
  }
}
