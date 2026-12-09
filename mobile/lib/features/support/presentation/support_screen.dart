import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Frequently asked questions (INTAKE §11 « Assistance »). The contact address comes with the
/// legal identity of the publisher (Q5).
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final faq = [
      (l10n.faqEnableQ, l10n.faqEnableA),
      (l10n.faqWarningQ, l10n.faqWarningA),
      (l10n.faqPrivacyQ, l10n.faqPrivacyA),
      (l10n.faqSwitchQ, l10n.faqSwitchA),
      (l10n.faqLanguageQ, l10n.faqLanguageA),
      (l10n.faqWordsQ, l10n.faqWordsA),
      (l10n.faqOfflineQ, l10n.faqOfflineA),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.supportTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          for (final (question, answer) in faq)
            ExpansionTile(
              title: Text(question),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [Text(answer)],
            ),
        ],
      ),
    );
  }
}
