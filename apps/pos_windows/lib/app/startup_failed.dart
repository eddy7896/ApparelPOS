import 'package:flutter/material.dart';

import '../data/encryption/database_errors.dart';

/// Shown when the app cannot start, so the window is never just blank. When the
/// database or its key is the problem, it offers to set the old data aside.
class StartupFailedApp extends StatelessWidget {
  const StartupFailedApp({super.key, required this.error, this.setAside});

  final Object error;

  /// Moves the old data aside and returns the folder it went to.
  final Future<String> Function()? setAside;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Apparel PoS',
    home: _StartupFailedScreen(
      error: error,
      // Only for a database or key that will not open: never as a way round a
      // build without encryption, or an unrelated fault.
      setAside:
          error is KeyMissing ||
              error is WrongDatabaseKey ||
              error is DatabaseUnreadable ||
              error is KeyUnreadable
          ? setAside
          : null,
    ),
  );
}

class _StartupFailedScreen extends StatefulWidget {
  const _StartupFailedScreen({required this.error, required this.setAside});

  final Object error;
  final Future<String> Function()? setAside;

  @override
  State<_StartupFailedScreen> createState() => _StartupFailedScreenState();
}

class _StartupFailedScreenState extends State<_StartupFailedScreen> {
  String? _movedTo;
  String? _problem;
  bool _busy = false;

  Future<void> _startAgain() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start again and keep the old data aside?'),
        content: const Text(
          'The app will start empty, as on a new computer. The old data is '
          'moved to another folder, not deleted. To get your shop data back '
          'you need a backup file and your recovery key.',
        ),
        actions: [
          TextButton(
            key: const Key('startup-set-aside-cancel'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('startup-set-aside-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Move it aside'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      final folder = await widget.setAside!();
      if (mounted) {
        setState(() => _movedTo = folder);
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _problem = 'Nothing was moved. $e');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'The app could not start',
                  key: Key('startup-failed-title'),
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text('The database could not be opened. Details:'),
                const SizedBox(height: 8),
                SelectableText(
                  widget.error.toString(),
                  key: const Key('startup-failed-error'),
                ),
                if (_movedTo != null) ...[
                  const SizedBox(height: 24),
                  SelectableText(
                    'The old data is now in:\n$_movedTo\n\n'
                    'Close this window and open Apparel PoS again. To bring '
                    'your data back, choose "This is a new computer: restore '
                    'from a backup" on the first screen.',
                  ),
                ] else if (widget.setAside != null) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'First close this window and open the app again. Do not '
                    'delete any files. If this keeps happening and you have a '
                    'backup and your recovery key (or there is no shop data '
                    'yet), you can start again.',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    key: const Key('startup-set-aside'),
                    onPressed: _busy ? null : _startAgain,
                    child: const Text(
                      'Start again, keeping the old data aside',
                    ),
                  ),
                ],
                if (_problem != null) ...[
                  const SizedBox(height: 12),
                  SelectableText(_problem!),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
