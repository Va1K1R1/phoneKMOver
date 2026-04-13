import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'debug_overlay_screen.dart';
import '../services/settings_notifier.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Consumer<SettingsNotifier>(
        builder: (context, settings, child) {
          return ListView(
            children: [
              _SectionHeader(title: 'Appearance'),
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between dark and light themes'),
                value: settings.themeMode == ThemeMode.dark,
                onChanged: (v) => settings.toggleTheme(),
                secondary: const Icon(Icons.brightness_4),
              ),
              const Divider(),
              _SectionHeader(title: 'Mouse Settings'),
              ListTile(
                title: const Text('Global Mouse Sensitivity'),
                subtitle: Text('Current: ${settings.globalMouseSensitivity.toStringAsFixed(1)}'),
                secondary: const Icon(Icons.mouse),
              ),
              Slider(
                value: settings.globalMouseSensitivity,
                min: 0.1,
                max: 5.0,
                divisions: 49,
                label: settings.globalMouseSensitivity.toStringAsFixed(1),
                onChanged: (v) => settings.setGlobalMouseSensitivity(v),
              ),
              const Divider(),
              _SectionHeader(title: 'Feedback'),
              SwitchListTile(
                title: const Text('Haptic Feedback'),
                subtitle: const Text('Vibrate on key interception'),
                value: settings.hapticEnabled,
                onChanged: (v) => settings.setHapticEnabled(v),
                secondary: const Icon(Icons.vibration),
              ),
              const Divider(),
              _SectionHeader(title: 'Localization'),
              ListTile(
                title: const Text('Language'),
                subtitle: Text(settings.language == 'en' ? 'English' : 'Korean'),
                secondary: const Icon(Icons.language),
                onTap: () {
                  _showLanguageDialog(context, settings);
                },
              ),
              const Divider(),
              _SectionHeader(title: 'Developer Tools'),
              ListTile(
                title: const Text('Debug Overlay'),
                subtitle: const Text('View live key interception stream'),
                secondary: const Icon(Icons.bug_report),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DebugOverlayScreen()),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showLanguageDialog(BuildContext context, SettingsNotifier settings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Language'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('English'),
              trailing: settings.language == 'en' ? const Icon(Icons.check) : null,
              onTap: () {
                settings.setLanguage('en');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Korean / 한국어'),
              trailing: settings.language == 'ko' ? const Icon(Icons.check) : null,
              onTap: () {
                settings.setLanguage('ko');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).primaryColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
