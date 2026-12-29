import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'ai_consent_dialog.dart';

/// Confirms account deletion. Email accounts must enter their password first:
/// Firebase refuses to delete an old session, and that must be found out
/// before any data is removed. Apple accounts confirm in the Apple sheet.
class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  late final bool _needsPassword =
      context.read<AuthProvider>().needsPasswordToDelete;
  bool _isDeleting = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final password = _passwordController.text;
    if (_needsPassword && password.isEmpty) {
      setState(() => _error = 'Enter your password to continue.');
      return;
    }
    setState(() {
      _isDeleting = true;
      _error = null;
    });

    final authProvider = context.read<AuthProvider>();
    final success = await authProvider.deleteAccount(
      password: _needsPassword ? password : null,
    );
    if (success) await clearAiConsent();
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop();
      return;
    }
    // errorMessage is null when the user closed the Apple sheet
    setState(() {
      _isDeleting = false;
      _error = authProvider.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isDeleting,
      child: AlertDialog(
        scrollable: true,
        title: const Row(
          children: [
            Icon(Icons.warning_rounded, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Expanded(child: Text('Delete Account')),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your account will be permanently deleted.\n\nThis action cannot be undone. All your data will be cleared.\n\nDo you want to continue?',
            ),
            if (_needsPassword) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _passwordController,
                obscureText: true,
                enabled: !_isDeleting,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(labelText: 'Your password'),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Colors.red.shade700)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _isDeleting ? null : _delete,
            child:
                _isDeleting
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Text(
                      'Yes, Delete',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
          ),
        ],
      ),
    );
  }
}
