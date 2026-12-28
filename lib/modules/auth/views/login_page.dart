import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../widgets/saas_motion.dart';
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
            SaasFocusField(
              focusColor: InventoryAuthPalette.goldPrimary,
              child: TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                style: InventoryAuthPalette.inputTextStyle,
                cursorColor: InventoryAuthPalette.goldBright,
                decoration: buildAuthInputDecoration(
                  label: 'Email',
                  hint: 'nama@gmail.com',
                  prefixIcon: Icons.email_outlined,
                ),
                validator: _authController.validateEmail,
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => SaasFocusField(
                focusColor: InventoryAuthPalette.goldPrimary,
                child: TextFormField(
                  controller: _passwordController,
                  obscureText: _authController.obscureLoginPassword.value,
                  textInputAction: TextInputAction.done,
                  style: InventoryAuthPalette.inputTextStyle,
                  cursorColor: InventoryAuthPalette.goldBright,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: buildAuthInputDecoration(
                    label: 'Password',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      onPressed: () {
                        _authController.obscureLoginPassword.toggle();
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          _authController.obscureLoginPassword.value
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          key: ValueKey(
                            _authController.obscureLoginPassword.value,
                          ),
                          color: InventoryAuthPalette.textMuted,
                        ),
                      ),
                    ),
                  ),
                  validator: _authController.validatePassword,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Obx(
              () => SaasActionButton(
                onPressed: _submit,
                isLoading: _authController.isLoading.value,
                backgroundColor: InventoryAuthPalette.goldPrimary,
                foregroundColor: InventoryAuthPalette.textOnAccent,
                gradient: InventoryAuthPalette.ctaGradient,
                borderRadius: 16,
                icon: Icons.login_rounded,
                label: 'Masuk',
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Divider(color: InventoryAuthPalette.inputBorder)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: TextStyle(
                      color: InventoryAuthPalette.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: InventoryAuthPalette.inputBorder)),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Belum punya akun?',
                  style: TextStyle(
                    color: InventoryAuthPalette.textMuted,
                    fontSize: 13,
                  ),
                ),
                TextButton(
                  onPressed: () => Get.toNamed(Routes.register),
                  style: TextButton.styleFrom(
                    foregroundColor: InventoryAuthPalette.goldBright,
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
