import 'package:flutter/material.dart';
import '../theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
  const TextStyle heading = TextStyle(color: AppColors.primaryColor, fontSize: 16, fontWeight: FontWeight.w700);
  const TextStyle body = TextStyle(color: Colors.white70, fontSize: 14, height: 1.4);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _policySection(title: 'Introduction', bodyText: 'FinWise ("we", "our", or "us") is committed to protecting your privacy. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application. Developed by Rehman Ibrahim , Laraib Malik.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'Information We Collect', bodyText: 'We collect information that you provide directly when you use the app (for example, profile information), as well as certain device and usage information. We do not sell your personal information to third parties.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'How We Use Information', bodyText: 'We use the information to provide, maintain, and improve our services (including budgeting, goals tracking, reminders, and analytics). We may use aggregated or anonymized data for analytics and product improvements.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'Data Storage & Security', bodyText: 'We store certain data locally on your device (using secure storage mechanisms). We follow best practices to protect your data, but please be aware that no system is completely secure.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'Third-Party Services', bodyText: 'We may use third-party libraries and services (for example, analytics or crash reporting). Those services have their own privacy practices.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'Your Choices', bodyText: 'You can manage app preferences, notifications, and delete local data via the settings screen. If you delete your account, local data and preferences will be cleared.', heading: heading, bodyStyle: body),
              const SizedBox(height: 12),
              _policySection(title: 'Contact Us', bodyText: 'If you have questions about this policy, contact us at support@finwise.co.pk. Developed by Rehman Ibrahim , Laraib Malik.', heading: heading, bodyStyle: body),

              const SizedBox(height: 24),
              Center(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryColor, foregroundColor: Colors.black),
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _policySection({required String title, required String bodyText, required TextStyle heading, required TextStyle bodyStyle}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surfaceColor,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: heading),
        const SizedBox(height: 8),
        Text(bodyText, style: bodyStyle),
      ],
    ),
  );
}
