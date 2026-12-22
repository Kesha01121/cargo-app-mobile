import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/validators.dart';

/// Утасны талбар: зөвхөн цифр, 8 орон.
class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(8),
      ],
      validator: validatePhone,
      decoration: const InputDecoration(labelText: 'Утас'),
    );
  }
}
