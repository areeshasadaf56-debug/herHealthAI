import 'package:flutter/material.dart' hide Text;
import '../l10n/app_text.dart';
import '../l10n/language_switch.dart';
import 'package:provider/provider.dart';
import '../providers/cycle_provider.dart';
import '../theme/app_theme.dart';
import '../utils/email.dart';
import '../widgets/micro_interactions.dart';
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
    if (!isValidEmail(email)) {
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

    // Account created but NOT signed in: there is no session until the
    // email is verified. The verify screen requests the 6-digit code
    // itself; on success it signs the user in, records the consent they
    // just accepted here (now that the account identity is established),
    // and lands on Home. The whole stack is replaced so "back" can't
    // return to a half-created sign-up form.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => VerifyEmailScreen(
          email: cycle.emailNeedingVerification ?? email,
          password: password,
          recordConsentOnSuccess: true,
        ),
      ),
      (route) => false,
    );
  }

  // ---------------------------------------------------------------------
  // Two short steps instead of one long form (Miller's law):
  //   step 0 = who you are (name, email)
  //   step 1 = keep it safe (password, terms)
  // ---------------------------------------------------------------------

  int _step = 0;

  @override
  void initState() {
    super.initState();
    // The button and progress bar react as she types.
    for (final c in [
      _nameController,
      _emailController,
      _passwordController,
      _confirmController,
    ]) {
      c.addListener(_onTyping);
    }
  }

  void _onTyping() {
    if (mounted) setState(() {});
  }

  bool get _emailOk => isValidEmail(_emailController.text.trim());

  /// What still stops this step, in plain words; null when ready. The
  /// main button shows this instead of silently doing nothing.
  String? get _missing {
    if (_step == 0) {
      if (_nameController.text.trim().isEmpty) {
        return 'Add your name to continue';
      }
      if (_emailController.text.trim().isEmpty) {
        return 'Add your email to continue';
      }
      if (!_emailOk) return 'Enter a valid email to continue';
      return null;
    }
    if (_passwordController.text.length < 6) {
      return 'Password needs at least 6 characters';
    }
    if (_confirmController.text != _passwordController.text) {
      return "Passwords don't match yet";
    }
    if (!_acceptedTerms) return 'Accept the terms to continue';
    return null;
  }

  /// Starts a little full and grows with every field (goal gradient).
  double get _progress {
    var p = 0.2;
    if (_nameController.text.trim().isNotEmpty) p += 0.15;
    if (_emailOk) p += 0.15;
    if (_passwordController.text.length >= 6) p += 0.15;
    if (_confirmController.text.isNotEmpty &&
        _confirmController.text == _passwordController.text) {
      p += 0.15;
    }
    if (_acceptedTerms) p += 0.1;
    if (_isSubmitting) p = 1;
    return p.clamp(0.0, 1.0);
  }

  void _next() {
    if (_step == 0) {
      setState(() {
        _step = 1;
        _errorText = null;
      });
    } else {
      _handleSignUp();
    }
  }

  void _back() {
    if (_step == 1) {
      setState(() => _step = 0);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: _topBar(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.08, 0),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_step),
                      child: _step == 0 ? _stepAboutYou() : _stepSecure(),
                    ),
                  ),
                ),
              ),
              // The one main button, big and at the bottom by the thumb
              // (Hick + Fitts). Grey + says what's missing until ready.
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: ExplainedButton(
                  key: const ValueKey('signup-next'),
                  label: _step == 0 ? 'Continue' : 'Create account',
                  icon: _step == 0
                      ? Icons.arrow_forward_rounded
                      : Icons.favorite_rounded,
                  missing: _missing,
                  busy: _isSubmitting,
                  onPressed: _next,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                // Wrap: drops "Sign In" to a second line on narrow phones
                // with large text instead of overflowing.
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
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

  Widget _topBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: _back,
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
            const SizedBox(width: 12),
            Text(
              tr('Step {n} of 2', {'n': _step + 1}),
              style: AppTextStyles.sans(
                size: 12,
                weight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            const LanguageSwitch(),
          ],
        ),
        const SizedBox(height: 14),
        // Progress starts a little full, so finishing feels close.
        TweenAnimationBuilder<double>(
          tween: Tween(end: _progress),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              key: const ValueKey('signup-progress'),
              value: v,
              minHeight: 7,
              backgroundColor: AppColors.cardBorder,
              valueColor: const AlwaysStoppedAnimation(AppColors.dustyRose),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTextStyles.sans(size: 12, weight: FontWeight.w600),
    ),
  );

  Widget _stepAboutYou() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Create Account', style: AppTextStyles.serif(size: 24)),
        const SizedBox(height: 8),
        Text(
          'Join Wellness Saheli to start tracking your cycle.',
          style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        _label('Name'),
        _buildTextField(controller: _nameController, hint: 'Your name'),
        const SizedBox(height: 18),
        _label('Email'),
        _buildTextField(
          controller: _emailController,
          hint: 'Email address',
          keyboardType: TextInputType.emailAddress,
        ),
      ],
    );
  }

  Widget _stepSecure() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Keep it safe', style: AppTextStyles.serif(size: 24)),
        const SizedBox(height: 8),
        Text(
          'Almost there! Pick a password only you know.',
          style: AppTextStyles.sans(size: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        _label('Password'),
        _buildTextField(
          controller: _passwordController,
          hint: 'At least 6 characters',
          obscureText: _obscurePassword,
          suffixIcon: IconButton(
            tooltip: tr(_obscurePassword ? 'Show password' : 'Hide password'),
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
        _label('Confirm Password'),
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
                semanticLabel: tr(
                  'I agree to the Terms of Use and the Privacy Policy',
                ),
                onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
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
                        MaterialPageRoute(builder: (_) => const TermsScreen()),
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
          const SizedBox(height: 12),
          Text(
            _errorText!,
            style: AppTextStyles.sans(size: 12, color: AppColors.periodRed),
          ),
        ],
      ],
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
