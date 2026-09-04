import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/home_screen.dart';
import 'services/api_service.dart';
import 'services/content_service.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Print the backend URL on every launch. A wrong API_BASE presents itself as
  // "no internet" while the phone is plainly online, which is a genuinely
  // confusing failure — this makes the cause visible in one line of logcat.
  debugPrint('SPNF: API_BASE = ${ApiService.baseUrl}');

  // Load the bundled knowledge base before the first frame. It is a local
  // asset read, so this is fast and cannot fail on a bad connection — the app
  // is fully usable from this point even with no network at all.
  await ContentService.instance.load();

  final prefs = await SharedPreferences.getInstance();
  runApp(SpnfApp(initialLang: prefs.getString('lang') ?? 'mr'));
}

class SpnfApp extends StatefulWidget {
  final String initialLang;
  const SpnfApp({super.key, required this.initialLang});

  @override
  State<SpnfApp> createState() => _SpnfAppState();
}

class _SpnfAppState extends State<SpnfApp> {
  late String _lang = widget.initialLang;

  Future<void> _setLang(String lang) async {
    setState(() => _lang = lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', lang);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SPNF Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(),
      home: HomeScreen(lang: _lang, onLangChanged: _setLang),
    );
  }
}
