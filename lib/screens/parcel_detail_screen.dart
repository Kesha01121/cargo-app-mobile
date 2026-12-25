import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_exception.dart';
import '../core/format.dart';
import '../core/parcel_rules.dart';
import '../core/router.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../providers/auth_provider.dart';
import '../providers/my_parcels_provider.dart';
import '../widgets/barcode.dart';
import '../widgets/label_card.dart';
import '../widgets/message_view.dart';
import '../widgets/route_line.dart';

/// Нэг ачаа: шошго (жин, үнэ, баркод) ба 5 зогсоолтой маршрут.
class ParcelDetailScreen extends StatefulWidget {
  const ParcelDetailScreen({super.key, required this.parcelId});

  final int parcelId;

  @override
  State<ParcelDetailScreen> createState() => _ParcelDetailScreenState();
}

class _ParcelDetailScreenState extends State<ParcelDetailScreen> {
  late Future<ParcelDetails> _details = _load();

  Future<ParcelDetails> _load() =>
      context.read<MyParcelsProvider>().getDetails(widget.parcelId);

  void _reload() {
    setState(() {
      _details = _load();
    });
  }

  Future<void> _edit(Parcel parcel) async {
    await context.push(Routes.editParcel(parcel.id), extra: parcel);
    if (mounted) _reload();
  }

  Future<void> _delete(Parcel parcel) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ачааг устгах уу?'),
        content: Text('${parcel.trackCode} бүртгэлээс бүрмөсөн устна.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Устгах'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<MyParcelsProvider>().delete(parcel.id);
      if (mounted) context.pop();
    } on CargoException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ачааны явц')),
      body: FutureBuilder(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final details = snapshot.data;
          if (details == null) {
            final error = snapshot.error;
            return MessageView(
              icon: Icons.error_outline,
              message: error is CargoException
                  ? error.message
                  : 'Ачааг уншиж чадсангүй',
              actionLabel: 'Дахин оролдох',
              onAction: _reload,
            );
          }
          return _buildDetails(details);
        },
      ),
    );
  }

  Widget _buildDetails(ParcelDetails details) {
    final parcel = details.parcel;
    final user = context.watch<AuthProvider>().user;
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        LabelCard(
          stub: Barcode(parcel.trackCode),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(parcel.description, style: text.titleLarge),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _fact('Жин', formatWeight(parcel.weightGrams)),
                  ),
                  Expanded(child: _fact('Үнэ', formatPrice(parcel.price))),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        RouteMap(status: parcel.status, history: details.history),
        if (user != null && canModify(user, parcel)) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _edit(parcel),
                  child: const Text('Засах'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _delete(parcel),
                  child: Text(
                    'Устгах',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _fact(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}
