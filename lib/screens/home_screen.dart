import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/profile_notifier.dart';
import '../models/game_profile.dart';
import 'mapping_editor_screen.dart';
import 'settings_screen.dart';
import '../services/accessibility_bridge.dart';
import '../services/settings_notifier.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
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
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('FPS KeyMapper'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
            child: Row(
              children: [
                _PermissionChip(label: 'Overlay', isGranted: _overlayGranted),
                const SizedBox(width: 8),
                _PermissionChip(label: 'Accessibility', isGranted: _accessibilityGranted),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer<ProfileNotifier>(
        builder: (context, notifier, child) {
          if (notifier.profiles.isEmpty) {
            return const Center(
              child: Text('No profiles yet. Create one!'),
            );
          }
          return ListView.builder(
            itemCount: notifier.profiles.length,
            itemBuilder: (context, index) {
              final profile = notifier.profiles[index];
              final isActive = notifier.activeProfile?.id == profile.id;
              return ListTile(
                title: Text(profile.name),
                subtitle: Text('${profile.mappings.length} mappings'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: isActive,
                      onChanged: (value) {
                        if (value) {
                          final sensitivity = context.read<SettingsNotifier>().globalMouseSensitivity;
                          notifier.activateProfile(profile.id, globalMouseSensitivity: sensitivity);
                        } else {
                          notifier.deactivateProfile();
                        }
                      },
                    ),
                    PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'delete') {
                          _showDeleteConfirm(context, profile);
                        } else if (action == 'duplicate') {
                          notifier.duplicateProfile(profile.id);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                        const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MappingEditorScreen(profile: profile),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateProfileDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showDeleteConfirm(BuildContext context, GameProfile profile) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Profile'),
        content: Text('Are you sure you want to delete "${profile.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              context.read<ProfileNotifier>().deleteProfile(profile.id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showCreateProfileDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Profile'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Profile Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                context.read<ProfileNotifier>().createProfile(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _PermissionChip extends StatelessWidget {
  final String label;
  final bool isGranted;

  const _PermissionChip({required this.label, required this.isGranted});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isGranted ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isGranted ? Colors.green : Colors.red),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGranted ? Icons.check_circle : Icons.error,
            size: 14,
            color: isGranted ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isGranted ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
