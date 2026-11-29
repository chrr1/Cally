import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/calendar/presentation/screens/calendar_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Aktifkan Edge-to-Edge display (transparan status bar & navigation bar Android)
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Inisialisasi tema tersimpan (Dark/Light mode persistence)
  await ThemeController.instance.init();

  // Inisialisasi Layanan Notifikasi & Alarm Background
  await NotificationService.instance.init();

  runApp(const CallyApp());
}

class CallyApp extends StatefulWidget {
  const CallyApp({super.key});

  @override
  State<CallyApp> createState() => _CallyAppState();
}

class _CallyAppState extends State<CallyApp> {
  @override
  void initState() {
    super.initState();
    ThemeController.instance.addListener(_onThemeChanged);
    _applySystemUi(ThemeController.instance.isDarkMode);
  }

  @override
  void dispose() {
    ThemeController.instance.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    _applySystemUi(ThemeController.instance.isDarkMode);
    if (mounted) setState(() {});
  }

  void _applySystemUi(bool isDark) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cally',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode:
          ThemeController.instance.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const CalendarScreen(),
    );
  }
}
