import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_exception.dart';
import '../core/format.dart';
import '../core/price.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../models/parcel.dart';
import '../models/parcel_details.dart';
import '../models/parcel_status.dart';
import '../providers/admin_parcels_provider.dart';
import '../widgets/message_view.dart';
import '../widgets/parcel_label.dart';
import '../widgets/route_line.dart';

class AdminParcelScreen extends StatefulWidget {
  const AdminParcelScreen({super.key, required this.parcelId});

  final int parcelId;

  @override
  State<AdminParcelScreen> createState() => _AdminParcelScreenState();
}

class _AdminParcelScreenState extends State<AdminParcelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weight = TextEditingController();
  ParcelDetails? _details;
  String? _loadError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final provider = context.read<AdminParcelsProvider>();
    ParcelDetails? details;
    String? error;
    try {
      details = await provider.getDetails(widget.parcelId);
    } on CargoException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('Ачаа уншихад алдаа: $e');
      error = 'Ачааг уншиж чадсангүй';
    }
    if (!mounted) return;
    setState(() {
      _details = details;
      _loadError = error;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _isSaving = true);
    try {
      await action();
    } on CargoException catch (e) {
      _showMessage(e.message);
    } catch (e) {
      debugPrint('Ачаа хадгалахад алдаа: $e');
      _showMessage('Хадгалж чадсангүй. Дахин оролдоно уу');
    }
    await _load();
    if (mounted) setState(() => _isSaving = false);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _saveWeight(Parcel parcel) {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final grams = parseWeightGrams(_weight.text)!;
    final provider = context.read<AdminParcelsProvider>();
    _run(() async {
      await provider.setWeight(parcel.id, grams);
      _weight.clear();
    });
  }

  Future<void> _advance(Parcel parcel, ParcelStatus next) async {
    if (_weight.text.isNotEmpty) {
      _showMessage('Бичсэн жингээ эхлээд хадгална уу');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('«${next.label}» болгох уу?'),
        content: const Text('Төлөвийг буцаах боломжгүй.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Болих'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Тийм'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final provider = context.read<AdminParcelsProvider>();
    await _run(() => provider.changeStatus(parcel.id, next));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ачаа')),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loadError != null) {
      return MessageView(
        icon: Icons.error_outline,
        message: _loadError!,
        actionLabel: 'Дахин оролдох',
        onAction: _load,
      );
    }
    final details = _details;
    if (details == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final parcel = details.parcel;
    final next = parcel.status.next;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ParcelLabel(
          parcel: parcel,
          owner: '${details.ownerName}, ${details.ownerPhone}',
        ),
        if (parcel.status == ParcelStatus.arrived) ...[
          const SizedBox(height: 16),
          _buildWeightForm(parcel),
        ],
        const SizedBox(height: 20),
        RouteMap(status: parcel.status, history: details.history),
        if (next != null) ...[
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: CargoColors.tape,
              foregroundColor: CargoColors.ink,
            ),
            onPressed: _isSaving ? null : () => _advance(parcel, next),
            child: Text('«${next.label}» болгох'),
          ),
        ],
      ],
    );
  }

  Widget _buildWeightForm(Parcel parcel) {
    return Material(
      color: CargoColors.label,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _weight,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: validateWeight,
                autovalidateMode: AutovalidateMode.onUserInteractionIfError,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: parcel.weightGrams == null
                      ? 'Жин бүртгэх'
                      : 'Жинг засах',
                  suffixText: 'кг',
                  helperText: _pricePreview(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _isSaving ? null : () => _saveWeight(parcel),
                child: const Text('Жин хадгалах'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _pricePreview() {
    if (validateWeight(_weight.text) != null) return 'Үнэ автоматаар бодогдоно';
    final grams = parseWeightGrams(_weight.text)!;
    return 'Үнэ: ${formatMoney(calculatePrice(grams))}';
  }
}
