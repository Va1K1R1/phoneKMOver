import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/game_profile.dart';
import '../models/key_mapping.dart';
import '../services/profile_notifier.dart';
import '../services/settings_notifier.dart';
import '../utils/key_code_mapper.dart';

class MappingEditorScreen extends StatefulWidget {
  final GameProfile profile;

  const MappingEditorScreen({super.key, required this.profile});

  @override
  State<MappingEditorScreen> createState() => _MappingEditorScreenState();
}

class _MappingEditorScreenState extends State<MappingEditorScreen> {
  late GameProfile _editingProfile;
  late GameProfile _originalProfile;
  File? _backgroundImage;
  final _picker = ImagePicker();
  KeyMapping? _waitingForSwipeEnd;

  @override
  void initState() {
    super.initState();
    _editingProfile = widget.profile;
    _originalProfile = widget.profile;
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _backgroundImage = File(pickedFile.path);
      });
    }
  }

  void _saveProfile() {
    final sensitivity = context.read<SettingsNotifier>().globalMouseSensitivity;
    context.read<ProfileNotifier>().updateProfile(_editingProfile, globalMouseSensitivity: sensitivity);
    setState(() {
      _originalProfile = _editingProfile;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile saved')),
    );
  }

  bool get _isDirty => _editingProfile != _originalProfile;

  Future<void> _addMappingAt(Offset position) async {
    final keyInfo = await _showKeyCaptureDialog();
    if (keyInfo == null) return;

    final actionType = await _showActionTypeDialog();
    if (actionType == null) return;

    final newMapping = KeyMapping(
      keyCode: keyInfo.keyCode,
      keyLabel: keyInfo.keyLabel,
      x: position.dx,
      y: position.dy,
      actionType: actionType,
      // Default values
      holdIntervalMs: actionType == ActionType.hold ? 50 : null,
      joystickRadius: actionType == ActionType.joystick ? 100 : null,
      swipeDurationMs: actionType == ActionType.swipe ? 300 : null,
    );

    setState(() {
      _editingProfile = _editingProfile.copyWith(
        mappings: [..._editingProfile.mappings, newMapping],
      );
    });
  }

  Future<({int keyCode, String keyLabel})?> _showKeyCaptureDialog() async {
    return showDialog<({int keyCode, String keyLabel})>(
      context: context,
      builder: (context) => _KeyCaptureDialog(),
    );
  }

  Future<ActionType?> _showActionTypeDialog() async {
    return showDialog<ActionType>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Select Action Type'),
        children: ActionType.values.map((type) {
          return SimpleDialogOption(
            onPressed: () => Navigator.pop(context, type),
            child: Row(
              children: [
                Icon(_getActionIcon(type)),
                const SizedBox(width: 12),
                Text(type.name.toUpperCase()),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _getActionIcon(ActionType type) {
    switch (type) {
      case ActionType.tap: return Icons.touch_app;
      case ActionType.hold: return Icons.timer;
      case ActionType.joystick: return Icons.games;
      case ActionType.swipe: return Icons.swipe;
      case ActionType.mouseMove: return Icons.mouse;
    }
  }

  void _showMappingDetailDialog(KeyMapping mapping) {
    showDialog(
      context: context,
      builder: (context) => _MappingDetailDialog(
        mapping: mapping,
        onUpdate: (updated) {
          setState(() {
            final index = _editingProfile.mappings.indexWhere((m) => m.id == updated.id);
            if (index != -1) {
              final newMappings = List<KeyMapping>.from(_editingProfile.mappings);
              newMappings[index] = updated;
              _editingProfile = _editingProfile.copyWith(mappings: newMappings);
            }
          });
        },
        onDelete: () {
          setState(() {
            final newMappings = _editingProfile.mappings.where((m) => m.id != mapping.id).toList();
            _editingProfile = _editingProfile.copyWith(mappings: newMappings);
          });
        },
      ),
    );
  }

  Future<bool> _showDiscardDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard Changes?'),
        content: const Text('You have unsaved changes. Do you want to discard them?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDirty,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _showDiscardDialog();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: Text('Editing: ${_editingProfile.name}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.image),
            onPressed: _pickImage,
            tooltip: 'Load Background',
          ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _saveProfile,
            tooltip: 'Save Profile',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background
          Positioned.fill(
            child: _backgroundImage != null
                ? Image.file(_backgroundImage!, fit: BoxFit.cover)
                : Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Text('Load a game screenshot as background',
                          style: TextStyle(color: Colors.white54)),
                    ),
                  ),
          ),
          // Mapping Layer
          Positioned.fill(
            child: GestureDetector(
              onTapUp: (details) {
                if (_waitingForSwipeEnd != null) {
                  final index = _editingProfile.mappings.indexWhere((m) => m.id == _waitingForSwipeEnd!.id);
                  if (index != -1) {
                    setState(() {
                      final updated = _waitingForSwipeEnd!.copyWith(
                        swipeEndX: details.localPosition.dx,
                        swipeEndY: details.localPosition.dy,
                      );
                      final newMappings = List<KeyMapping>.from(_editingProfile.mappings);
                      newMappings[index] = updated;
                      _editingProfile = _editingProfile.copyWith(mappings: newMappings);
                      _waitingForSwipeEnd = null;
                    });
                  }
                  return;
                }
                _addMappingAt(details.localPosition);
              },
              child: Container(
                color: Colors.transparent,
                child: Stack(
                  children: [
                    // Grid background
                    if (_backgroundImage == null) const _GridBackground(),
                    // Swipe Arrow layer
                    CustomPaint(
                      size: Size.infinite,
                      painter: _SwipeArrowPainter(mappings: _editingProfile.mappings),
                    ),
                    ..._editingProfile.mappings.map((mapping) {
                      return _DraggableMappingChip(
                        mapping: mapping,
                        onUpdate: (updated) {
                          setState(() {
                            final index = _editingProfile.mappings.indexWhere((m) => m.id == updated.id);
                            if (index != -1) {
                              final newMappings = List<KeyMapping>.from(_editingProfile.mappings);
                              newMappings[index] = updated;
                              _editingProfile = _editingProfile.copyWith(mappings: newMappings);
                            }
                          });
                        },
                        onTap: () => _showMappingDetailDialog(mapping),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _addMappingAt(const Offset(100, 100)); // Default center-ish
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _DraggableMappingChip extends StatelessWidget {
  final KeyMapping mapping;
  final ValueChanged<KeyMapping> onUpdate;
  final VoidCallback onTap;

  const _DraggableMappingChip({
    required this.mapping,
    required this.onUpdate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Positioned(
      left: mapping.x - 25,
      top: mapping.y - 25,
      child: GestureDetector(
        onPanUpdate: (details) {
          final newX = (mapping.x + details.delta.dx).clamp(25.0, size.width - 25.0);
          final newY = (mapping.y + details.delta.dy).clamp(25.0, size.height - 100.0);
          onUpdate(KeyMapping(
            id: mapping.id,
            keyCode: mapping.keyCode,
            keyLabel: mapping.keyLabel,
            x: newX,
            y: newY,
            actionType: mapping.actionType,
            holdIntervalMs: mapping.holdIntervalMs,
            joystickRadius: mapping.joystickRadius,
            joystickDirection: mapping.joystickDirection,
            swipeEndX: mapping.swipeEndX,
            swipeEndY: mapping.swipeEndY,
            swipeDurationMs: mapping.swipeDurationMs,
            mouseSensitivity: mapping.mouseSensitivity,
            invertY: mapping.invertY,
          ));
        },
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (mapping.actionType == ActionType.swipe && mapping.swipeEndX != null && mapping.swipeEndY != null)
              // This is a placeholder; we use a separate painter for the arrows to avoid clipping issues.
              const SizedBox.shrink(),
            if (mapping.actionType == ActionType.joystick && mapping.joystickRadius != null)
              Container(
                width: mapping.joystickRadius! * 2,
                height: mapping.joystickRadius! * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.green.withOpacity(0.5), width: 2),
                  color: Colors.green.withOpacity(0.1),
                ),
              ),
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: _getActionColor(mapping.actionType).withOpacity(0.7),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(color: Colors.black26, blurRadius: 4, spreadRadius: 1),
                ],
              ),
              child: Center(
                child: Text(
                  mapping.keyLabel,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getActionColor(ActionType type) {
    switch (type) {
      case ActionType.tap: return Colors.blue;
      case ActionType.hold: return Colors.orange;
      case ActionType.joystick: return Colors.green;
      case ActionType.swipe: return Colors.purple;
      case ActionType.mouseMove: return Colors.red;
    }
  }
}

class _KeyCaptureDialog extends StatefulWidget {
  @override
  State<_KeyCaptureDialog> createState() => _KeyCaptureDialogState();
}

class _KeyCaptureDialogState extends State<_KeyCaptureDialog> {
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _focusNode,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          final keyCode = KeyCodeMapper.getAndroidKeyCode(event.logicalKey);
          if (keyCode != null) {
            Navigator.pop(context, (keyCode: keyCode, keyLabel: event.logicalKey.keyLabel));
          }
        }
      },
      child: AlertDialog(
        title: const Text('Capture Key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Press a key on your keyboard or select a mouse button below:'),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              children: [
                _mouseButtonChip('L-Click', KeyCodeMapper.mouseLeftClick),
                _mouseButtonChip('R-Click', KeyCodeMapper.mouseRightClick),
                _mouseButtonChip('M-Click', KeyCodeMapper.mouseMiddleClick),
                _mouseButtonChip('Mouse-M', KeyCodeMapper.mouseMove),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Widget _mouseButtonChip(String label, int code) {
    return ActionChip(
      label: Text(label),
      onPressed: () => Navigator.pop(context, (keyCode: code, keyLabel: label)),
    );
  }
}

class _MappingDetailDialog extends StatefulWidget {
  final KeyMapping mapping;
  final ValueChanged<KeyMapping> onUpdate;
  final VoidCallback onDelete;

  const _MappingDetailDialog({
    required this.mapping,
    required this.onUpdate,
    required this.onDelete,
  });

  @override
  State<_MappingDetailDialog> createState() => _MappingDetailDialogState();
}

class _MappingDetailDialogState extends State<_MappingDetailDialog> {
  late int _holdInterval;
  late double _radius;
  late double _sensitivity;
  late bool _invertY;
  late int _swipeDuration;

  @override
  void initState() {
    super.initState();
    _holdInterval = widget.mapping.holdIntervalMs ?? 50;
    _radius = widget.mapping.joystickRadius ?? 100;
    _sensitivity = widget.mapping.mouseSensitivity ?? 1.0;
    _invertY = widget.mapping.invertY ?? false;
    _swipeDuration = widget.mapping.swipeDurationMs ?? 300;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Config: ${widget.mapping.keyLabel}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Action Type'),
              subtitle: Text(widget.mapping.actionType.name.toUpperCase()),
            ),
            if (widget.mapping.actionType == ActionType.hold) ...[
              const Divider(),
              const Text('Hold Interval (ms)'),
              Slider(
                value: _holdInterval.toDouble(),
                min: 10,
                max: 500,
                divisions: 49,
                label: '$_holdInterval ms',
                onChanged: (v) => setState(() => _holdInterval = v.toInt()),
              ),
            ],
            if (widget.mapping.actionType == ActionType.joystick) ...[
              const Divider(),
              const Text('Joystick Radius'),
              Slider(
                value: _radius,
                min: 50,
                max: 300,
                divisions: 25,
                label: '${_radius.toInt()} px',
                onChanged: (v) => setState(() => _radius = v),
              ),
              DropdownButton<JoystickDirection>(
                value: widget.mapping.joystickDirection ?? JoystickDirection.up,
                isExpanded: true,
                items: JoystickDirection.values.map((d) {
                  return DropdownMenuItem(value: d, child: Text('Direction: ${d.name.toUpperCase()}'));
                }).toList(),
                onChanged: (d) {
                  if (d != null) {
                    widget.onUpdate(KeyMapping(
                      id: widget.mapping.id,
                      keyCode: widget.mapping.keyCode,
                      keyLabel: widget.mapping.keyLabel,
                      x: widget.mapping.x,
                      y: widget.mapping.y,
                      actionType: widget.mapping.actionType,
                      joystickRadius: _radius,
                      joystickDirection: d,
                    ));
                  }
                },
              ),
            ],
            if (widget.mapping.actionType == ActionType.mouseMove) ...[
              const Divider(),
              const Text('Sensitivity'),
              Slider(
                value: _sensitivity,
                min: 0.1,
                max: 5.0,
                divisions: 49,
                label: _sensitivity.toStringAsFixed(1),
                onChanged: (v) => setState(() => _sensitivity = v),
              ),
              SwitchListTile(
                title: const Text('Invert Y Axis'),
                value: _invertY,
                onChanged: (v) => setState(() => _invertY = v),
              ),
            ],
            if (widget.mapping.actionType == ActionType.swipe) ...[
              const Divider(),
              const Text('Swipe Duration (ms)'),
              Slider(
                value: _swipeDuration.toDouble(),
                min: 50,
                max: 1000,
                divisions: 19,
                label: '$_swipeDuration ms',
                onChanged: (v) => setState(() => _swipeDuration = v.toInt()),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  final screenState = context.findAncestorStateOfType<_MappingEditorScreenState>();
                  if (screenState != null) {
                    // We need to tell the screen that we want to set the end position
                    // One way is to set the state in screenState and pop.
                    // Let's use a simpler way: just pop and pass a special result if needed?
                    // Or call a callback.
                    screenState.setState(() {
                      screenState._waitingForSwipeEnd = widget.mapping;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tap on screen to set swipe END position')),
                    );
                  }
                },
                icon: const Icon(Icons.ads_click),
                label: const Text('Set End Position'),
              ),
              if (widget.mapping.swipeEndX != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text('End: (${widget.mapping.swipeEndX!.toInt()}, ${widget.mapping.swipeEndY!.toInt()})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: widget.onDelete,
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: const Text('Delete'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onUpdate(KeyMapping(
              id: widget.mapping.id,
              keyCode: widget.mapping.keyCode,
              keyLabel: widget.mapping.keyLabel,
              x: widget.mapping.x,
              y: widget.mapping.y,
              actionType: widget.mapping.actionType,
              holdIntervalMs: _holdInterval,
              joystickRadius: _radius,
              joystickDirection: widget.mapping.joystickDirection,
              mouseSensitivity: _sensitivity,
              invertY: _invertY,
              swipeEndX: widget.mapping.swipeEndX,
              swipeEndY: widget.mapping.swipeEndY,
              swipeDurationMs: _swipeDuration,
            ));
            Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _SwipeArrowPainter extends CustomPainter {
  final List<KeyMapping> mappings;

  _SwipeArrowPainter({required this.mappings});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.purple.withOpacity(0.7)
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final headPaint = Paint()
      ..color = Colors.purple.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    for (final mapping in mappings) {
      if (mapping.actionType == ActionType.swipe &&
          mapping.swipeEndX != null &&
          mapping.swipeEndY != null) {
        
        final start = Offset(mapping.x, mapping.y);
        final end = Offset(mapping.swipeEndX!, mapping.swipeEndY!);

        // Draw dashed line
        _drawDashedLine(canvas, start, end, paint);

        // Draw arrowhead
        _drawArrowhead(canvas, start, end, 15, headPaint);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    const dashWidth = 8.0;
    const dashSpace = 4.0;
    final totalDistance = (end - start).distance;
    final direction = (end - start) / totalDistance;

    double currentDistance = 0;
    while (currentDistance < totalDistance) {
      final nextDistance = (currentDistance + dashWidth).clamp(0.0, totalDistance);
      canvas.drawLine(
        start + direction * currentDistance,
        start + direction * nextDistance,
        paint,
      );
      currentDistance += dashWidth + dashSpace;
    }
  }

  void _drawArrowhead(Canvas canvas, Offset start, Offset end, double size, Paint paint) {
    final direction = (end - start).direction;
    final path = Path();
    path.moveTo(end.dx, end.dy);
    path.lineTo(
      end.dx - size * math.cos(direction - math.pi / 6),
      end.dy - size * math.sin(direction - math.pi / 6),
    );
    path.lineTo(
      end.dx - size * math.cos(direction + math.pi / 6),
      end.dy - size * math.sin(direction + math.pi / 6),
    );
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SwipeArrowPainter oldDelegate) => mappings != oldDelegate.mappings;
}

class _GridBackground extends StatelessWidget {
  const _GridBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GridPainter(),
      child: Container(),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1.0;

    const spacing = 40.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
