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

  AuthController get _authController => Get.find<AuthController>();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
      formChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: buildAuthInputDecoration(
                label: 'Email',
                hint: 'nama@gmail.com',
                prefixIcon: Icons.email_outlined,
              ),
              validator: _authController.validateEmail,
            ),
            const SizedBox(height: 16),
            Obx(
              () => TextFormField(
                controller: _passwordController,
                obscureText: _authController.obscureLoginPassword.value,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: buildAuthInputDecoration(
                  label: 'Password',
                  prefixIcon: Icons.lock_outline_rounded,
                  suffixIcon: IconButton(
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
            const SizedBox(height: 24),
            Obx(
              () => FilledButton(
                onPressed: _authController.isLoading.value ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: InventoryAuthPalette.slateDark,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _authController.isLoading.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text(
                        'Masuk',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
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
                    foregroundColor: InventoryAuthPalette.accentIndigo,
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
    );
  }
}
