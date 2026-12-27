import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/router.dart';
import '../core/theme.dart';
import '../providers/admin_parcels_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/logout_button.dart';
import '../widgets/message_view.dart';
import '../widgets/parcel_tile.dart';
import '../widgets/route_filter.dart';
import '../widgets/sync_error_banner.dart';
import '../widgets/tape_stripe.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user;
    if (user != null) context.read<AdminParcelsProvider>().open(user);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    context.read<AdminParcelsProvider>().setSearch('');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdminParcelsProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бүх ачаа'),
        actions: [
          IconButton(
            tooltip: 'Шинэчлэх',
            icon: const Icon(Icons.refresh),
            onPressed: provider.refresh,
          ),
          const LogoutButton(),
        ],
      ),
      body: Column(
        children: [
          const TapeStripe(),
          if (provider.syncError case final error? when !provider.hasError)
            SyncErrorBanner(error),
          Material(
            color: CargoColors.label,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _search,
                    onChanged: provider.setSearch,
                    decoration: InputDecoration(
                      hintText: 'Трак код эсвэл эзний утас',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        tooltip: 'Цэвэрлэх',
                        icon: const Icon(Icons.close),
                        onPressed: _clearSearch,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  RouteFilter(
                    countOf: provider.countOf,
                    selected: provider.status,
                    onTap: provider.toggleStatus,
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: _buildList(provider)),
        ],
      ),
    );
  }

  Widget _buildList(AdminParcelsProvider provider) {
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
      return SingleChildScrollView(
        child: MessageView(
          icon: Icons.inventory_2_outlined,
          message: provider.isFiltered
              ? 'Тохирох ачаа олдсонгүй'
              : 'Бүртгүүлсэн ачаа алга',
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: provider.parcels.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, index) {
        final item = provider.parcels[index];
        return ParcelTile(
          parcel: item.parcel,
          owner: '${item.ownerName}, ${item.ownerPhone}',
          onTap: () => context.push(Routes.adminParcel(item.parcel.id)),
        );
      },
    );
  }
}
