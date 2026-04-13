import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/accessibility_bridge.dart';

class DebugOverlayScreen extends StatefulWidget {
  const DebugOverlayScreen({super.key});

  @override
  State<DebugOverlayScreen> createState() => _DebugOverlayScreenState();
}

class _DebugOverlayScreenState extends State<DebugOverlayScreen> {
  final List<String> _logs = [];
  final ScrollController _scrollController = ScrollController();

  @override
  Widget build(BuildContext context) {
    final bridge = context.read<AccessibilityBridge>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Overlay'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => _logs.clear()),
          ),
        ],
      ),
      body: StreamBuilder<dynamic>(
        stream: bridge.eventStream,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final event = snapshot.data;
            _logs.insert(0, "[${DateTime.now().toString().split(' ').last}] ${event.toString()}");
            if (_logs.length > 100) _logs.removeLast();
          }

          return ListView.builder(
            controller: _scrollController,
            itemCount: _logs.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: Text(
                  _logs[index],
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    color: Colors.greenAccent,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
