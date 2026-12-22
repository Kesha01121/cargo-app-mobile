import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/router.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_form_layout.dart';
import '../widgets/password_field.dart';
import '../widgets/phone_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Амжилттай бол router өөрөө ролийн нүүр рүү шилжүүлнэ.
  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthProvider>().login(_phone.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Form(
      key: _formKey,
      child: AuthFormLayout(
        title: 'Нэвтрэх',
        fields: [
          PhoneField(controller: _phone),
          PasswordField(controller: _password, onSubmitted: _submit),
        ],
        error: auth.error,
        isBusy: auth.isBusy,
        submitLabel: 'Нэвтрэх',
        onSubmit: _submit,
        linkLabel: 'Бүртгэлгүй юу? Бүртгүүлэх',
        onLink: () {
          auth.clearError();
          context.go(Routes.register);
        },
      ),
    );
  }
}
