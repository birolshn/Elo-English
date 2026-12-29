import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                16,
                MediaQuery.of(context).padding.top + 8,
                16,
                24,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [primaryColor, primaryColor.withBlue(220)],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                  ),
                  const Expanded(
                    child: Text(
                      'Privacy Policy',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final url = Uri.parse(
                        'https://birolshn.github.io/Elo-English/privacy_policy.html',
                      );
                      if (await canLaunchUrl(url)) {
                        await launchUrl(
                          url,
                          mode: LaunchMode.externalApplication,
                        );
                      }
                    },
                    icon: const Icon(Icons.language, color: Colors.white),
                    tooltip: 'View Online',
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Last updated: December 29, 2026',
                      style: TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 24),
                    _buildSection(
                      '1. Data Collection',
                      'Elo English collects the following data:\n• Account Information: Email address and display name (via Firebase Authentication). If you use Sign in with Apple, we receive the name and email address you choose to share; this can be a private relay address from Apple\n• Usage Data: Progress statistics, completed scenarios and practice time\n• Practice Content: What you say or type during practice, as text, and the scenarios you create\n• Audio Data: Microphone access during speaking practice only. Your speech is turned into text by Apple\'s speech recognition\n• Profile Photo: Optionally uploaded profile image\n• Purchase Data: Subscription status (via RevenueCat)\n• Advertising Attribution: If you installed the app after tapping an Apple Ads ad, which campaign and keyword it came from (via Apple AdServices). We do not track you across other companies\' apps or websites',
                    ),
                    _buildSection(
                      '2. Data Usage',
                      'Collected data is used for: account management, personalizing the English practice experience, progress tracking and leaderboards (your display name is visible to other learners there), subscription management, measuring our own advertising, and improving app performance.',
                    ),
                    _buildSection(
                      '3. AI Features',
                      'Elo\'s AI partner runs on Google Gemini, a third-party AI service. With your permission, which the app asks for before your first AI practice, what you say or type (as text) and the scenarios you create are sent through our server to Google Gemini to generate replies, corrections and scores.\n\nYour voice recordings, account name and email address are not sent to Google Gemini. Please avoid sharing private details during practice. If you do not give permission, the AI practice features stay off.\n\nText that the app reads aloud is sent to Google Cloud Text-to-Speech to create the voice.',
                    ),
                    _buildSection(
                      '4. Third-Party Services',
                      'Our app uses these services:\n• Google Firebase: account, sign-in and progress storage\n• Google Gemini: AI conversations, feedback and scoring\n• Google Cloud Text-to-Speech: spoken replies\n• Apple: Sign in with Apple, speech recognition, App Store payments and Apple Ads attribution\n• RevenueCat: subscription management and Apple Ads attribution\n• Render: hosting of our server',
                    ),
                    _buildSection(
                      '5. Data Security',
                      'Your data is protected with HTTPS encryption. Firebase authentication follows industry-standard security practices.',
                    ),
                    _buildSection(
                      '6. Data Retention and Deletion',
                      'Your account data is retained as long as your account is active. You can delete your account from within the app (Account > Delete My Account), which permanently deletes your account and the progress stored with it. Your AI permission is stored on your device and is removed when you delete your account or the app. To ask about any other data, contact us at the address below.',
                    ),
                    _buildSection(
                      '7. Children\'s Privacy',
                      'This app is not intended for children under 13 and does not knowingly collect personal information from children under 13.',
                    ),
                    _buildSection(
                      '8. Changes',
                      'This privacy policy may be updated from time to time. Changes will be posted to this page.',
                    ),
                    _buildSection(
                      '9. Contact',
                      'For questions about our privacy policy, contact: birolsahin037@gmail.com',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
