import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'label_card.dart';
import 'tape_stripe.dart';

/// Нэвтрэх, бүртгүүлэх дэлгэцийн нийтлэг хүрээ. Форм нь ачааны шошго дээр,
/// илгээх товч нь урагддаг тасалбар дээр байрлана.
class AuthFormLayout extends StatelessWidget {
  const AuthFormLayout({
    super.key,
    required this.title,
    required this.fields,
    required this.error,
    required this.isBusy,
    required this.submitLabel,
    required this.onSubmit,
    required this.linkLabel,
    required this.onLink,
  });

  final String title;
  final List<Widget> fields;
  final String? error;
  final bool isBusy;
  final String submitLabel;
  final VoidCallback onSubmit;
  final String linkLabel;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: CargoColors.ink,
              padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
              child: const Text(
                'КАРГО',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6,
                ),
              ),
            ),
            const TapeStripe(),
            Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 440),
                padding: const EdgeInsets.all(20),
                child: LabelCard(
                  stub: _buildStub(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: theme.textTheme.titleLarge),
                      for (final field in fields) ...[
                        const SizedBox(height: 12),
                        field,
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          error!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStub() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      FilledButton(
        onPressed: isBusy ? null : onSubmit,
        child: isBusy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(submitLabel),
      ),
      const SizedBox(height: 4),
      TextButton(onPressed: isBusy ? null : onLink, child: Text(linkLabel)),
    ],
  );
}
