import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/routes/app_routes.dart';
import '../../../widgets/saas_motion.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_shell.dart';

/// Halaman Registrasi akun baru InventoryPro.
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  AuthController get _authController => Get.find<AuthController>();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    _authController.register(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      showBackButton: true,
      formTitle: 'Buat Akun InventoryPro',
      formSubtitle: 'Lengkapi data berikut untuk mulai mengelola stok barang',
      formChild: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SaasFocusField(
              focusColor: InventoryAuthPalette.goldPrimary,
              child: TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                style: InventoryAuthPalette.inputTextStyle,
                cursorColor: InventoryAuthPalette.goldBright,
                decoration: buildAuthInputDecoration(
                  label: 'Nama Lengkap',
                  hint: 'Masukkan nama Anda',
                  prefixIcon: Icons.person_outline_rounded,
                ),
                validator: _authController.validateName,
              ),
            ),
            const SizedBox(height: 14),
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
                  hint: 'nama@perusahaan.com',
                  prefixIcon: Icons.email_outlined,
                ),
                validator: _authController.validateEmail,
              ),
            ),
            const SizedBox(height: 14),
            Obx(
              () => SaasFocusField(
                focusColor: InventoryAuthPalette.goldPrimary,
                child: TextFormField(
                  controller: _passwordController,
                  obscureText: _authController.obscureRegisterPassword.value,
                  textInputAction: TextInputAction.next,
                  style: InventoryAuthPalette.inputTextStyle,
                  cursorColor: InventoryAuthPalette.goldBright,
                  onChanged: (_) => setState(() {}),
                  decoration: buildAuthInputDecoration(
                    label: 'Password',
                    prefixIcon: Icons.lock_outline_rounded,
                    suffixIcon: IconButton(
                      onPressed: () {
                        _authController.obscureRegisterPassword.toggle();
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          _authController.obscureRegisterPassword.value
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          key: ValueKey(
                            _authController.obscureRegisterPassword.value,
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
            PasswordStrengthIndicator(
              password: _passwordController.text,
              trackColor: InventoryAuthPalette.inputBorder,
              mutedColor: InventoryAuthPalette.textMuted,
            ),
            const SizedBox(height: 14),
            Obx(
              () => SaasFocusField(
                focusColor: InventoryAuthPalette.goldPrimary,
                child: TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _authController.obscureConfirmPassword.value,
                  textInputAction: TextInputAction.done,
                  style: InventoryAuthPalette.inputTextStyle,
                  cursorColor: InventoryAuthPalette.goldBright,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: buildAuthInputDecoration(
                    label: 'Konfirmasi Password',
                    prefixIcon: Icons.lock_reset_outlined,
                    suffixIcon: IconButton(
                      onPressed: () {
                        _authController.obscureConfirmPassword.toggle();
                      },
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Icon(
                          _authController.obscureConfirmPassword.value
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          key: ValueKey(
                            _authController.obscureConfirmPassword.value,
                          ),
                          color: InventoryAuthPalette.textMuted,
                        ),
                      ),
                    ),
                  ),
                  validator: (value) => _authController.validateConfirmPassword(
                    value,
                    _passwordController.text,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Obx(
              () => SaasActionButton(
                onPressed: _submit,
                isLoading: _authController.isLoading.value,
                backgroundColor: InventoryAuthPalette.goldPrimary,
                foregroundColor: InventoryAuthPalette.textOnAccent,
                gradient: InventoryAuthPalette.ctaGradient,
                borderRadius: 16,
                icon: Icons.person_add_alt_1_rounded,
                label: 'Daftar',
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Sudah punya akun?',
                  style: TextStyle(color: InventoryAuthPalette.textMuted),
                ),
                TextButton(
                  onPressed: () => Get.offNamed(Routes.login),
                  style: TextButton.styleFrom(
                    foregroundColor: InventoryAuthPalette.goldBright,
                  ),
                  child: const Text(
                    'Masuk di sini',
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
