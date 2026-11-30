import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_theme.dart';

/// The running app's origin (G-4: never from config); tests and non-web runs fall back.
final appOriginProvider = Provider<String>((ref) {
  final base = Uri.base;
  return base.hasScheme && (base.scheme == 'http' || base.scheme == 'https') ? base.origin : 'http://localhost:8788';
});

/// G-4 text. Never the title, Message, Photos or Opening Date (spec: Invite Message after sealing).
String inviteMessage({required String recipientName, required String recipientEmail, required String ownerName, required String appOrigin}) =>
    "Hi $recipientName, I've sealed a TimeCapsule message for you. It will open on a date I picked. "
    'To read it when it opens, sign up with this email: $recipientEmail\n\n$appOrigin/sign-up\n\n— $ownerName';

/// "Let {name} know": copyable text; TimeCapsule itself sends nothing (ADR-0001).
Future<void> showInviteDialog(BuildContext context, WidgetRef ref, {required String recipientName, required String recipientEmail, required String ownerName}) {
  final text = inviteMessage(recipientName: recipientName, recipientEmail: recipientEmail, ownerName: ownerName, appOrigin: ref.read(appOriginProvider));
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Let $recipientName know'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.readingWidth),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, spacing: AppSpacing.md, children: [
          const Text('TimeCapsule never contacts them. Send this yourself:'),
          SelectableText(text),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        FilledButton(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: text));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Copied.')));
          },
          child: const Text('Copy invite'),
        ),
      ],
    ),
  );
}
