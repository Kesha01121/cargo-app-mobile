import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../widgets/barcode.dart';
import '../widgets/label_card.dart';
import '../widgets/logout_button.dart';
import '../widgets/tape_stripe.dart';

class CustomerHomeScreen extends StatelessWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Миний ачаа'),
        actions: const [LogoutButton()],
      ),
      // Ачааны жагсаалт энд орно.
      body: user == null ? const SizedBox() : _RecipientLabel(user: user),
    );
  }
}

/// Хэрэглэгчийн өөрийнх нь шошго: ачаа авахдаа утасныхаа баркодыг үзүүлнэ.
class _RecipientLabel extends StatelessWidget {
  const _RecipientLabel({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      children: [
        const TapeStripe(),
        Padding(
          padding: const EdgeInsets.all(20),
          child: LabelCard(
            stub: Barcode(user.phone),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Хүлээн авагч', style: text.bodyMedium),
                Text(user.name, style: text.headlineMedium),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
