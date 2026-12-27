import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/router.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/my_parcels_provider.dart';
import '../widgets/barcode.dart';
import '../widgets/label_card.dart';
import '../widgets/logout_button.dart';
import '../widgets/message_view.dart';
import '../widgets/parcel_tile.dart';
import '../widgets/sync_error_banner.dart';
import '../widgets/tape_stripe.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) context.read<MyParcelsProvider>().open(user);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyParcelsProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Миний ачаа'),
        actions: [
          IconButton(
            tooltip: 'Шинэчлэх',
            icon: const Icon(Icons.refresh),
            onPressed: provider.refresh,
          ),
          const LogoutButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: CargoColors.tape,
        foregroundColor: CargoColors.ink,
        icon: const Icon(Icons.add),
        label: const Text('Ачаа нэмэх'),
        onPressed: () => context.push(Routes.newParcel),
      ),
      body: Column(
        children: [
          const TapeStripe(),
          if (provider.syncError case final error? when !provider.hasError)
            SyncErrorBanner(error),
          Expanded(child: _buildBody(provider)),
        ],
      ),
    );
  }

  Widget _buildBody(MyParcelsProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.hasError) {
      return MessageView(
        icon: Icons.error_outline,
        message: provider.syncError ?? 'Ачааны жагсаалтыг уншиж чадсангүй',
        actionLabel: 'Дахин оролдох',
        onAction: provider.refresh,
      );
    }
    if (provider.parcels.isEmpty) {
      return const MessageView(
        icon: Icons.inventory_2_outlined,
        message: 'Ачаа алга. Трак кодоо оруулж эхний ачаагаа нэмээрэй.',
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _TotalLabel(provider: provider),
        for (final parcel in provider.parcels) ...[
          const SizedBox(height: 12),
          ParcelTile(
            parcel: parcel,
            onTap: () => context.push(Routes.parcel(parcel.id)),
          ),
        ],
      ],
    );
  }
}

class _TotalLabel extends StatelessWidget {
  const _TotalLabel({required this.provider});

  final MyParcelsProvider provider;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final user = context.watch<AuthProvider>().user;
    return LabelCard(
      stub: user == null ? const SizedBox() : Barcode(user.phone, height: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Нийт төлбөр'),
          Text(
            formatMoney(provider.totalDue),
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (provider.unweighedCount > 0)
            Text('${provider.unweighedCount} ачаа жинлээгүй тул ороогүй'),
        ],
      ),
    );
  }
}
