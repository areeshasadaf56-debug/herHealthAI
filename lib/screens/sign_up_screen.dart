import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../l10n/language_switch.dart';
import 'package:provider/provider.dart';
import '../providers/cycle_provider.dart';
import '../theme/app_theme.dart';
import '../services/auth_session.dart';
import '../services/health_profile_service.dart';
import 'data_privacy_screen.dart';
import 'terms_screen.dart';
import 'verify_email_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorText;
  bool _isSubmitting = false;

  /// Explicit, required acceptance of the Terms of Use and Privacy
  /// Policy before an account can be created (task 4.2).
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleSignUp() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final confirm = _confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      setState(() => _errorText = 'Please fill in all fields.');
      return;
    }
    if (!email.contains('@')) {
      setState(() => _errorText = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _errorText = 'Password must be at least 6 characters.');
      return;
    }
    if (password != confirm) {
      setState(() => _errorText = 'Passwords do not match.');
      return;
    }
    if (!_acceptedTerms) {
      setState(
        () => _errorText =
            'Please accept the Terms of Use and Privacy Policy to '
            'continue.',
      );
      return;
    }

    setState(() {
      _errorText = null;
      _isSubmitting = true;
    });

    final cycle = context.read<CycleProvider>();
    final error = await cycle.signUp(
      name: name,
      email: email,
      password: password,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _errorText = error;
        _isSubmitting = false;
      });
      return;
    }

    // Record the consent acceptance right away when the account
    // identity is already in hand (signup responses include a user id).
    // Best-effort: if this write can't complete, the one-time Home
    // dialog records consent on the account's next visit, so no path
    // leaves the acceptance unrecorded.
    await AuthSession.ensureLoaded();
    final consentUserId = AuthSession.userId;
    if (consentUserId != null && consentUserId.isNotEmpty) {
      await HealthProfileService().updateProfile(
        (p) => p.copyWith(
          privacySettings: p.privacySettings.copyWith(
            consentAcceptedAt: DateTime.now(),
          ),
        ),
      );
    }
    if (!mounted) return;

    // Account created but NOT signed in: email verification comes first.
    // The verify screen requests the 6-digit code itself; on success it
    // lands on Home exactly like a sign-in. The whole stack is replaced
    // so "back" can't return to a half-created sign-up form.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => VerifyEmailScreen(email: email)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        semanticLabel: tr('Back'),
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  const LanguageSwitch(),
                ],
              ),
              const SizedBox(height: 24),
              Text('Create Account', style: AppTextStyles.serif(size: 24)),
              const SizedBox(height: 8),
              Text(
                'Join Wellness Saheli to start tracking your cycle.',
                style: AppTextStyles.sans(
                  size: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Name',
                style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildTextField(controller: _nameController, hint: 'Your name'),
              const SizedBox(height: 18),
              Text(
                'Email',
                style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _emailController,
                hint: 'Email address',
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 18),
              Text(
                'Password',
                style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _passwordController,
                hint: 'At least 6 characters',
                obscureText: _obscurePassword,
                suffixIcon: IconButton(
                  tooltip: tr(
                    _obscurePassword ? 'Show password' : 'Hide password',
                  ),
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Confirm Password',
                style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _confirmController,
                hint: 'Re-enter your password',
                obscureText: _obscurePassword,
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _acceptedTerms,
                      onChanged: (v) =>
                          setState(() => _acceptedTerms = v ?? false),
                      activeColor: AppColors.primary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: AppTextStyles.sans(
                          size: 12,
                          color: AppColors.textSecondary,
                        ).copyWith(height: 1.4),
                        children: [
                          TextSpan(text: tr('I agree to the ')),
                          _linkSpan(
                            'Terms of Use',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const TermsScreen(),
                              ),
                            ),
                          ),
                          TextSpan(text: tr(' and the ')),
                          _linkSpan(
                            'Privacy Policy',
                            () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const DataPrivacyScreen(),
                              ),
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: AppTextStyles.sans(
                    size: 12,
                    color: AppColors.periodRed,
                  ),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _handleSignUp,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Sign Up',
                          style: AppTextStyles.sans(
                            size: 14,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account? ',
                      style: AppTextStyles.sans(
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Text(
                        'Sign In',
                        style: AppTextStyles.sans(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tappable link text inside the consent line (WidgetSpan instead of
  /// a TapGestureRecognizer so there's no recognizer to dispose).
  WidgetSpan _linkSpan(String label, VoidCallback onTap) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: GestureDetector(
        onTap: onTap,
        child: Text(
          label,
          style: AppTextStyles.sans(
            size: 12,
            weight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: AppTextStyles.sans(size: 14),
        cursorColor: AppColors.primary,
        decoration: InputDecoration(
          hintText: tr(hint),
          hintStyle: AppTextStyles.sans(
            size: 13,
            color: AppColors.textSecondary,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}
