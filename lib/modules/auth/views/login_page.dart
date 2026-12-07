import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_shell.dart';

/// Halaman Login InventoryPro menggunakan email dan password.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _passwordFocus = FocusNode();

  AuthController get _authController => Get.find<AuthController>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    _authController.login(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      formTitle: 'Selamat Datang',
      formSubtitle: 'Masuk untuk mengelola stok barang Anda',
      formChild: AutofillGroup(
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                style: const TextStyle(fontSize: 15),
                decoration: buildAuthInputDecoration(
                  label: 'Email',
                  hint: 'nama@gmail.com',
                  prefixIcon: Icons.email_outlined,
                ),
                validator: _authController.validateEmail,
              ),
              const SizedBox(height: 18),
              Obx(
                () => TextFormField(
                  controller: _passwordController,
                  focusNode: _passwordFocus,
                  obscureText: _authController.obscureLoginPassword.value,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _submit(),
                  style: const TextStyle(fontSize: 15),
                  decoration: buildAuthInputDecoration(
                    label: 'Password',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      tooltip: _authController.obscureLoginPassword.value
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                      onPressed: () {
                        _authController.obscureLoginPassword.toggle();
                      },
                      icon: Icon(
                        _authController.obscureLoginPassword.value
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: InventoryAuthPalette.textMuted,
                      ),
                    ),
                  ),
                  validator: _authController.validatePassword,
                ),
              ),
              const SizedBox(height: 28),
              Obx(
                () => SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _authController.isLoading.value ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: InventoryAuthPalette.oceanDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _authController.isLoading.value
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Masuk',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'atau',
                      style: TextStyle(
                        color: InventoryAuthPalette.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Belum punya akun?',
                    style: TextStyle(color: InventoryAuthPalette.textMuted),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed(Routes.register),
                    style: TextButton.styleFrom(
                      foregroundColor: InventoryAuthPalette.accentTeal,
                    ),
                    child: const Text(
                      'Daftar di sini',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
