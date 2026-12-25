import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/cargo_exception.dart';
import '../core/validators.dart';
import '../models/parcel.dart';
import '../providers/my_parcels_provider.dart';
import '../widgets/label_card.dart';

/// Ачаа нэмэх ба засах форм. [parcel] null бол шинээр нэмнэ.
class ParcelFormScreen extends StatefulWidget {
  const ParcelFormScreen({super.key, this.parcel});

  final Parcel? parcel;

  @override
  State<ParcelFormScreen> createState() => _ParcelFormScreenState();
}

class _ParcelFormScreenState extends State<ParcelFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _trackCode = TextEditingController(text: widget.parcel?.trackCode);
  late final _description = TextEditingController(
    text: widget.parcel?.description,
  );
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _trackCode.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final provider = context.read<MyParcelsProvider>();
    final parcel = widget.parcel;
    String? error;
    try {
      if (parcel == null) {
        await provider.add(
          trackCode: _trackCode.text,
          description: _description.text,
        );
      } else {
        await provider.update(
          parcel.id,
          trackCode: _trackCode.text,
          description: _description.text,
        );
      }
    } on CargoException catch (e) {
      error = e.message;
    } catch (e) {
      debugPrint('Ачаа хадгалахад алдаа: $e');
      error = 'Хадгалж чадсангүй. Дахин оролдоно уу';
    }
    if (!mounted) return;
    if (error == null) {
      context.pop();
    } else {
      setState(() {
        _isSaving = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.parcel == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Ачаа нэмэх' : 'Ачаа засах')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: LabelCard(
            stub: FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(isNew ? 'Нэмэх' : 'Хадгалах'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _trackCode,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  validator: validateTrackCode,
                  decoration: const InputDecoration(
                    labelText: 'Трак код',
                    helperText: '8–20 тэмдэгт, латин үсэг ба тоо',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  textCapitalization: TextCapitalization.sentences,
                  validator: validateDescription,
                  onFieldSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    labelText: 'Барааны тайлбар',
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
