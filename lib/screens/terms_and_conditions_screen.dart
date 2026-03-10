import 'package:flutter/material.dart';
import '../theme.dart';

class TermsAndConditionsScreen extends StatelessWidget {
  const TermsAndConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const TextStyle heading = TextStyle(color: AppColors.primaryColor, fontSize: 16, fontWeight: FontWeight.w700);
    const TextStyle body = TextStyle(color: Colors.white70, fontSize: 14, height: 1.45);

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        title: const Text('Terms & Conditions'),
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _termsSection(
                title: 'Acceptance of Terms',
                bodyText:
                    'By using FinWise (the "App"), you agree to be bound by these Terms & Conditions. If you do not agree, please do not use the App. Developed by Rehman Ibrahim , Laraib Malik.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 12),
              _termsSection(
                title: 'Use of the App',
                bodyText:
                    'You may use the App for personal finance management, budgeting, expense tracking, and related features. You are responsible for the accuracy of the data you enter into the App.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 12),
              _termsSection(
                title: 'Account and Security',
                bodyText:
                    'You are responsible for maintaining the confidentiality of your account credentials. Notify us immediately if you suspect unauthorized access. We are not liable for losses due to unauthorized access where you have not taken reasonable steps to secure your account.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 12),
              _termsSection(
                title: 'Data and Privacy',
                bodyText:
                    'Your use of data is governed by our Privacy Policy. We store certain information locally on your device and may use third-party services described in the Privacy Policy.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 12),
              _termsSection(
                title: 'Limitation of Liability',
                bodyText:
                    'To the maximum extent permitted by law, FinWise and its affiliates are not liable for indirect, incidental, or consequential damages arising from your use of the App.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 12),
              _termsSection(
                title: 'Changes to Terms',
                bodyText:
                    'We may update these Terms from time to time. We will notify users of material changes through the App or other reasonable means. Developed by Rehman Ibrahim , Laraib Malik.',
                heading: heading,
                bodyStyle: body,
              ),
              const SizedBox(height: 20),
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

Widget _termsSection({required String title, required String bodyText, required TextStyle heading, required TextStyle bodyStyle}) {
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
