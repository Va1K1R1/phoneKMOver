import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'repositories/profile_repository.dart';
import 'services/profile_notifier.dart';
import 'services/accessibility_bridge.dart';
import 'services/settings_notifier.dart';
import 'screens/permission_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = ProfileRepository();
  final accessibilityBridge = AccessibilityBridge();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ProfileNotifier(repository, accessibilityBridge)..loadProfiles(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsNotifier(),
        ),
        Provider.value(value: accessibilityBridge),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsNotifier>(
      builder: (context, settings, child) {
        return MaterialApp(
          title: 'FPS KeyMapper',
          themeMode: settings.themeMode,
          theme: ThemeData(
            brightness: Brightness.light,
            primarySwatch: Colors.blue,
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primarySwatch: Colors.blue,
            useMaterial3: true,
          ),
          home: const InitialScreen(),
        );
      },
    );
  }
}

class InitialScreen extends StatefulWidget {
  const InitialScreen({super.key});

  @override
  State<InitialScreen> createState() => _InitialScreenState();
}

class _InitialScreenState extends State<InitialScreen> {
  bool? _hasPermissions;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    _setupEventListener();
  }

  void _setupEventListener() {
    final bridge = context.read<AccessibilityBridge>();
    bridge.eventStream.listen((event) {
      if (event is Map && event['type'] == 'keyIntercepted') {
        final settings = context.read<SettingsNotifier>();
        if (settings.hapticEnabled) {
          HapticFeedback.lightImpact();
        }
      } else if (event is Map && event['type'] == 'profileAutoSwitched') {
        final profileName = event['profileName'] as String;
        context.read<ProfileNotifier>().handleAutoSwitch(profileName);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Auto-switched to: $profileName'),
            duration: const Duration(seconds: 2),
            backgroundColor: Colors.blueAccent,
          ),
        );
      }
    });
  }

  Future<void> _checkPermissions() async {
    final bridge = context.read<AccessibilityBridge>();
    final status = await bridge.checkPermissions();
    setState(() {
      _hasPermissions = status['overlay'] == true && status['accessibility'] == true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_hasPermissions == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _hasPermissions! ? const HomeScreen() : const PermissionScreen();
  }
}
