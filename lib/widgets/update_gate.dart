import 'package:flutter/material.dart';

import '../services/update_service.dart';

/// Wraps the app's home screen and runs Google Play in-app update checks:
/// once after the first frame, and again whenever the app returns to the
/// foreground (to resume a downloaded or interrupted update).
class UpdateGate extends StatefulWidget {
  const UpdateGate({
    super.key,
    required this.messengerKey,
    required this.child,
  });

  /// The MaterialApp's scaffoldMessengerKey, so the "Restart" snackbar
  /// shows on whatever screen the user is on.
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  @override
  State<UpdateGate> createState() => _UpdateGateState();
}

class _UpdateGateState extends State<UpdateGate> with WidgetsBindingObserver {
  final UpdateService _updates = UpdateService();
  bool _restartPromptShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _check(resumeOnly: true);
    }
  }

  Future<void> _check({bool resumeOnly = false}) {
    return _updates.check(
      resumeOnly: resumeOnly,
      onFlexibleDownloaded: _showRestartPrompt,
    );
  }

  void _showRestartPrompt() {
    if (!mounted || _restartPromptShown) return;
    _restartPromptShown = true;

    widget.messengerKey.currentState?.showSnackBar(
      SnackBar(
        content: const Text('A new version of RongaBiz is ready.'),
        duration: const Duration(days: 1), // stays until the user acts
        action: SnackBarAction(
          label: 'RESTART',
          onPressed: _updates.completeFlexibleUpdate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
