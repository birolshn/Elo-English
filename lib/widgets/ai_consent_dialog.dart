import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/privacy_policy_screen.dart';

const _consentKey = 'ai_data_consent_v1';

/// Call before opening anything that sends the user's words to the AI.
/// Asks once; returns false when the user declines, so nothing is sent.
/// (App Store guideline 5.1.2(i): permission before sharing with third-party AI.)
Future<bool> ensureAiConsent(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_consentKey) ?? false) return true;
  if (!context.mounted) return false;

  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const AiConsentDialog(),
  );
  if (agreed != true) return false;
  await prefs.setBool(_consentKey, true);
  return true;
}

/// Forget the answer (account deleted): the next user is asked again.
Future<void> clearAiConsent() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_consentKey);
}

class AiConsentDialog extends StatelessWidget {
  const AiConsentDialog({super.key});

  static const _dark = Color(0xFF1E293B);
  static const _muted = Color(0xFF475569);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Practice with AI',
        style: TextStyle(fontWeight: FontWeight.bold, color: _dark),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            "Elo's AI partner runs on Google Gemini, a third-party AI service. "
            'To reply to you and give feedback, Elo shares this with Google:',
            style: TextStyle(color: _muted, height: 1.45),
          ),
          const SizedBox(height: 14),
          _point(Icons.chat_bubble_outline_rounded,
              'What you say or type in conversations, calls, exams and pronunciation practice, as text'),
          _point(Icons.auto_awesome_outlined, 'Descriptions of scenarios you create'),
          const SizedBox(height: 4),
          const Text(
            'Your voice recordings, account name and email are not sent to the AI. '
            'Please avoid sharing private details while you practice.',
            style: TextStyle(color: _muted, height: 1.45),
          ),
          const SizedBox(height: 4),
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
            ),
            child: const Text('Read the Privacy Policy'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Agree & continue'),
        ),
      ],
    );
  }

  Widget _point(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF2563EB)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: _dark, height: 1.4)),
          ),
        ],
      ),
    );
  }
}
