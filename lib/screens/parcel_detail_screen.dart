import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_exception.dart';
import '../core/parcel_rules.dart';
import '../core/router.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../providers/auth_provider.dart';
import '../providers/my_parcels_provider.dart';
import '../widgets/message_view.dart';
import '../widgets/parcel_label.dart';
import '../widgets/route_line.dart';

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
    var message = 'Устгаж чадсангүй. Дахин оролдоно уу';
    try {
      await context.read<MyParcelsProvider>().delete(parcel.id);
      if (mounted) context.pop();
      return;
    } on CargoException catch (e) {
      message = e.message;
    } catch (e) {
      debugPrint('Ачаа устгахад алдаа: $e');
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    _reload();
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ParcelLabel(parcel: parcel),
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
}
