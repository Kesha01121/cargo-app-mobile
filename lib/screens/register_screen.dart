import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/router.dart';
import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_layout.dart';
import '../widgets/password_field.dart';
import '../widgets/phone_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthProvider>().register(
      name: _name.text,
      phone: _phone.text,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Form(
      key: _formKey,
      child: AuthFormLayout(
        title: 'Бүртгүүлэх',
        fields: [
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: validateName,
            decoration: const InputDecoration(labelText: 'Нэр'),
          ),
          PhoneField(controller: _phone),
          PasswordField(
            controller: _password,
            textInputAction: TextInputAction.next,
          ),
          PasswordField(
            controller: _confirm,
            label: 'Нууц үг давтах',
            validator: (value) =>
                value == _password.text ? null : 'Нууц үг таарахгүй байна',
            onSubmitted: _submit,
          ),
        ],
        error: auth.error,
        isBusy: auth.isBusy,
        submitLabel: 'Бүртгүүлэх',
        onSubmit: _submit,
        linkLabel: 'Бүртгэлтэй юу? Нэвтрэх',
        onLink: () {
          auth.clearError();
          context.go(Routes.login);
        },
      ),
    );
  }
}
