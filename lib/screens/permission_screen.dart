import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/accessibility_bridge.dart';
import 'home_screen.dart';

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> with WidgetsBindingObserver {
  bool _overlayGranted = false;
  bool _accessibilityGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final bridge = context.read<AccessibilityBridge>();
    final status = await bridge.checkPermissions();
    if (mounted) {
      setState(() {
        _overlayGranted = status['overlay'] == true;
        _accessibilityGranted = status['accessibility'] == true;
      });
      
      if (_overlayGranted && _accessibilityGranted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Setup Permissions')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'To use FPS KeyMapper, you need to grant the following permissions:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            _PermissionCard(
              title: 'Display Over Other Apps',
              description: 'Required to show the floating control HUD.',
              granted: _overlayGranted,
              onPressed: () => context.read<AccessibilityBridge>().openOverlaySettings(),
            ),
            const SizedBox(height: 16),
            _PermissionCard(
              title: 'Accessibility Service',
              description: 'Required to intercept key events and inject touch inputs.',
              granted: _accessibilityGranted,
              onPressed: () => context.read<AccessibilityBridge>().openAccessibilitySettings(),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _checkPermissions,
              child: const Text('Check Again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final String title;
  final String description;
  final bool granted;
  final VoidCallback onPressed;

  const _PermissionCard({
    required this.title,
    required this.description,
    required this.granted,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: granted ? Colors.green.withOpacity(0.1) : null,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  granted ? Icons.check_circle : Icons.error_outline,
                  color: granted ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(description),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: granted ? null : onPressed,
              child: Text(granted ? 'Granted' : 'Grant Permission'),
            ),
          ],
        ),
      ),
    );
  }
}
