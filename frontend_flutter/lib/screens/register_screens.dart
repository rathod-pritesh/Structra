import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/roles.dart';
import '../utils/validation.dart';
import '../widgets/structra_widgets.dart';

class RegisterFlowScreen extends StatefulWidget {
  final VoidCallback onBackToLogin;
  final void Function({
    required String name,
    required String email,
  }) onRegistrationSubmitted;

  const RegisterFlowScreen({
    super.key,
    required this.onBackToLogin,
    required this.onRegistrationSubmitted,
  });

  @override
  State<RegisterFlowScreen> createState() => _RegisterFlowScreenState();
}

class _RegisterFlowScreenState extends State<RegisterFlowScreen> {
  int _step = 1; // 1 = Personal, 2 = OTP, 3 = Password, 4 = Pending Admin Gate

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String? _nameErr;
  String? _emailErr;
  String? _otpErr;
  String? _passErr;
  String? _confirmErr;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submitStep1() {
    FocusScope.of(context).unfocus();
    final nameCheck = Validators.validateName(_nameCtrl.text);
    final emailCheck = Validators.validateEmail(_emailCtrl.text);

    if (!nameCheck.isValid || !emailCheck.isValid) {
      setState(() {
        _nameErr = nameCheck.error;
        _emailErr = emailCheck.error;
      });
      return;
    }
    setState(() => _step = 2);
  }

  void _submitStep2() {
    FocusScope.of(context).unfocus();
    if (_otpCtrl.text.trim() != demoOtpCode) {
      setState(() => _otpErr = 'Invalid code. Use demo OTP: $demoOtpCode');
      return;
    }
    setState(() {
      _otpErr = null;
      _step = 3;
    });
  }

  void _submitStep3() {
    FocusScope.of(context).unfocus();
    final passCheck = Validators.validatePassword(_passCtrl.text);
    final confirmCheck =
        Validators.validateConfirmPassword(_passCtrl.text, _confirmCtrl.text);

    if (!passCheck.isValid || !confirmCheck.isValid) {
      setState(() {
        _passErr = passCheck.error;
        _confirmErr = confirmCheck.error;
      });
      return;
    }

    widget.onRegistrationSubmitted(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
    );
    setState(() => _step = 4);
  }

  Widget _buildStepIndicator() {
    if (_step == 4) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        children: List.generate(3, (index) {
          final stepNum = index + 1;
          final active = stepNum <= _step;
          return Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
              decoration: BoxDecoration(
                color: active ? AppColors.secondary : AppColors.inputBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StructraTopBar(
        leading: _step < 4
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
                onPressed: () {
                  if (_step == 1) {
                    widget.onBackToLogin();
                  } else {
                    setState(() => _step -= 1);
                  }
                },
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStepIndicator(),
              if (_step == 1) _buildStep1(),
              if (_step == 2) _buildStep2(),
              if (_step == 3) _buildStep3(),
              if (_step == 4) _buildPendingGate(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandHeader(
          heading: 'Create your account',
          description: 'Step 1 of 3 — Enter your name and email address.',
        ),
        AuthInput(
          label: 'Full name',
          placeholder: 'Enter your full name',
          controller: _nameCtrl,
          textCapitalization: TextCapitalization.words,
          errorText: _nameErr,
          onChanged: (_) {
            if (_nameErr != null) setState(() => _nameErr = null);
          },
        ),
        AuthInput(
          label: 'Email address',
          placeholder: 'e.g. name@structra.in',
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          errorText: _emailErr,
          onChanged: (_) {
            if (_emailErr != null) setState(() => _emailErr = null);
          },
        ),
        const SizedBox(height: 4),
        PrimaryButton(title: 'Continue', onPressed: _submitStep1),
        const SizedBox(height: 18),
        const Row(
          children: [
            Expanded(child: Divider(color: AppColors.divider)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'OR',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(child: Divider(color: AppColors.divider)),
          ],
        ),
        const SizedBox(height: 18),
        GoogleSignInButton(
          label: 'Sign up with Google',
          onPressed: () => showGoogleDemoDialog(context),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Already have an account? ',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
            GestureDetector(
              onTap: widget.onBackToLogin,
              child: const Text(
                'Sign in',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BrandHeader(
          heading: 'Verify your email',
          description:
              'Step 2 of 3 — Enter the 6-digit code sent to ${_emailCtrl.text.trim()}.',
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.navyLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Text(
            'Demo Verification Code: $demoOtpCode',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        AuthInput(
          label: '6-digit OTP Code',
          placeholder: 'Enter $demoOtpCode',
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          errorText: _otpErr,
          onChanged: (_) {
            if (_otpErr != null) setState(() => _otpErr = null);
          },
        ),
        PrimaryButton(title: 'Verify & Continue', onPressed: _submitStep2),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const BrandHeader(
          heading: 'Create a password',
          description:
              'Step 3 of 3 — Set a strong password (8+ chars, 1 uppercase, 1 number).',
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.successLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded, color: AppColors.success, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Email Verified: ${_emailCtrl.text.trim()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        AuthInput(
          label: 'Password',
          placeholder: 'Create a strong password',
          controller: _passCtrl,
          isPassword: true,
          errorText: _passErr,
          onChanged: (_) {
            if (_passErr != null) setState(() => _passErr = null);
          },
        ),
        AuthInput(
          label: 'Confirm password',
          placeholder: 'Re-enter your password',
          controller: _confirmCtrl,
          isPassword: true,
          errorText: _confirmErr,
          onChanged: (_) {
            if (_confirmErr != null) setState(() => _confirmErr = null);
          },
        ),
        const SizedBox(height: 6),
        PrimaryButton(title: 'Submit Request to Admin', onPressed: _submitStep3),
      ],
    );
  }

  Widget _buildPendingGate() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.amberLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.secondary, width: 2),
            ),
            child: const Icon(
              Icons.hourglass_top_rounded,
              color: AppColors.secondary,
              size: 32,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.amberLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'PENDING ADMIN REVIEW',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Registration Submitted',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Thank you, ${_nameCtrl.text.trim()}. Your account has been sent to Admin to assign your role and approve access.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.inputBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _detailRow('Name', _nameCtrl.text.trim()),
                const Divider(height: 16),
                _detailRow('Email', _emailCtrl.text.trim()),
                const Divider(height: 16),
                _detailRow('Role', 'Assigned by Admin'),
                const Divider(height: 16),
                _detailRow('Status', 'Pending Approval'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            title: 'Back to Sign In',
            onPressed: widget.onBackToLogin,
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ],
    );
  }
}

class PasswordResetScreen extends StatefulWidget {
  final VoidCallback onBackToLogin;

  const PasswordResetScreen({super.key, required this.onBackToLogin});

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _emailCtrl = TextEditingController();
  String? _emailErr;
  bool _sent = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  void _sendReset() {
    final check = Validators.validateEmail(_emailCtrl.text);
    if (!check.isValid) {
      setState(() => _emailErr = check.error);
      return;
    }
    setState(() => _sent = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StructraTopBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
          onPressed: widget.onBackToLogin,
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandHeader(
                heading: 'Reset password',
                description:
                    'Enter your registered email to receive password reset instructions.',
              ),
              if (_sent)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Reset instructions prepared for ${_emailCtrl.text.trim()}.',
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              AuthInput(
                label: 'Email address',
                placeholder: 'Enter your email',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                errorText: _emailErr,
                onChanged: (_) {
                  if (_emailErr != null) setState(() => _emailErr = null);
                },
              ),
              PrimaryButton(
                title: _sent ? 'Back to Sign In' : 'Send Reset Link',
                onPressed: _sent ? widget.onBackToLogin : _sendReset,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
