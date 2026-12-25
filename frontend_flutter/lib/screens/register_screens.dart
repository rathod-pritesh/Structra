import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../utils/validation.dart';
import '../widgets/structra_widgets.dart';

class RegisterFlowScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onBackToLogin;

  const RegisterFlowScreen({
    super.key,
    required this.authService,
    required this.onBackToLogin,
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

  String? _verificationToken;
  String? _nameErr;
  String? _emailErr;
  String? _otpErr;
  String? _passErr;
  String? _confirmErr;
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitStep1() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final nameCheck = Validators.validateName(_nameCtrl.text);
    final emailCheck = Validators.validateEmail(_emailCtrl.text);

    if (!nameCheck.isValid || !emailCheck.isValid) {
      setState(() {
        _nameErr = nameCheck.error;
        _emailErr = emailCheck.error;
      });
      showAppToast(
        context,
        message: nameCheck.error ?? emailCheck.error!,
        type: ToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final msg = await widget.authService.sendRegisterOtp(_emailCtrl.text.trim());
      if (!mounted) return;
      showAppToast(context, message: msg, type: ToastType.success);
      setState(() => _step = 2);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 409) {
        setState(() => _emailErr = e.message);
      }
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to send verification code.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_isLoading || _isResending) return;
    setState(() => _isResending = true);
    try {
      final msg = await widget.authService.sendRegisterOtp(_emailCtrl.text.trim());
      if (!mounted) return;
      _verificationToken = null;
      _otpCtrl.clear();
      setState(() => _otpErr = null);
      showAppToast(context, message: msg, type: ToastType.success);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        _verificationToken = null;
        setState(() => _step = 2);
      }
      showAppToast(context, message: e.message, type: ToastType.error);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  Future<void> _submitStep2() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final otp = _otpCtrl.text.trim();
    if (otp.length != 6 || int.tryParse(otp) == null) {
      setState(() => _otpErr = 'Please enter the 6-digit OTP.');
      showAppToast(
        context,
        message: 'Please enter the 6-digit OTP.',
        type: ToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final token = await widget.authService.verifyRegisterOtp(
        email: _emailCtrl.text.trim(),
        otp: otp,
      );
      if (!mounted) return;
      _verificationToken = token;
      showAppToast(
        context,
        message: 'Email verified successfully!',
        type: ToastType.success,
      );
      setState(() {
        _otpErr = null;
        _step = 3;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _otpErr = e.message);
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'OTP verification failed.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitStep3() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final passCheck = Validators.validatePassword(_passCtrl.text);
    final confirmCheck =
        Validators.validateConfirmPassword(_passCtrl.text, _confirmCtrl.text);

    if (!passCheck.isValid || !confirmCheck.isValid) {
      setState(() {
        _passErr = passCheck.error;
        _confirmErr = confirmCheck.error;
      });
      showAppToast(
        context,
        message: passCheck.error ?? confirmCheck.error!,
        type: ToastType.error,
      );
      return;
    }

    final token = _verificationToken;
    if (token == null || token.isEmpty) {
      showAppToast(
        context,
        message: 'Verification expired. Please verify your email again.',
        type: ToastType.error,
      );
      setState(() => _step = 2);
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.authService.completeRegistration(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text,
        verificationToken: token,
      );
      _verificationToken = null;
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Account created! Awaiting Admin role assignment.',
        type: ToastType.success,
      );
      setState(() => _step = 4);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        _verificationToken = null;
        setState(() => _step = 2);
      }
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Registration failed. Please try again.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
    if (_step == 4) {
      return PendingAssignmentScreen(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        onBackToLogin: widget.onBackToLogin,
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StructraTopBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
          onPressed: _isLoading
              ? null
              : () {
                  if (_step == 1) {
                    widget.onBackToLogin();
                  } else if (_step == 2) {
                    _verificationToken = null;
                    _otpCtrl.clear();
                    setState(() {
                      _otpErr = null;
                      _step = 1;
                    });
                  } else {
                    setState(() => _step -= 1);
                  }
                },
        ),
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
        PrimaryButton(
          title: 'Continue',
          onPressed: _isLoading ? null : _submitStep1,
          loading: _isLoading,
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
              onTap: _isLoading ? null : widget.onBackToLogin,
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
              'Step 2 of 3 — Enter the 6-digit OTP sent to ${_emailCtrl.text.trim()}. It expires in 10 minutes.',
        ),
        AuthInput(
          label: '6-digit OTP Code',
          placeholder: 'Enter 6-digit code',
          controller: _otpCtrl,
          keyboardType: TextInputType.number,
          errorText: _otpErr,
          onChanged: (_) {
            if (_otpErr != null) setState(() => _otpErr = null);
          },
        ),
        PrimaryButton(
          title: 'Verify OTP',
          onPressed: _isLoading ? null : _submitStep2,
          loading: _isLoading,
        ),
        const SizedBox(height: 12),
        Center(
          child: TextButton(
            onPressed: (_isLoading || _isResending) ? null : _resendOtp,
            child: Text(
              _isResending ? 'Resending OTP...' : 'Resend OTP',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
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
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.successLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_rounded,
                      color: AppColors.success, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _nameCtrl.text.trim(),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Verified Email: ${_emailCtrl.text.trim()}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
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
        PrimaryButton(
          title: 'Create Account',
          onPressed: _isLoading ? null : _submitStep3,
          loading: _isLoading,
        ),
      ],
    );
  }
}

class PendingAssignmentScreen extends StatelessWidget {
  final String name;
  final String email;
  final VoidCallback onBackToLogin;

  const PendingAssignmentScreen({
    super.key,
    required this.name,
    required this.email,
    required this.onBackToLogin,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StructraTopBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Container(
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
                    'PENDING_ROLE_ASSIGNMENT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.secondary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Registration Successful',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your account has been created successfully. Your registration is now awaiting Admin review. You will be able to log in once the Admin assigns your role and activates your account.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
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
                      _detailRow('Name', name),
                      const Divider(height: 16),
                      _detailRow('Email', email),
                      const Divider(height: 16),
                      _detailRow('Status', 'Pending Admin Assignment'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                PrimaryButton(
                  title: 'Back to Login',
                  onPressed: onBackToLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class PasswordResetScreen extends StatefulWidget {
  final AuthService authService;
  final VoidCallback onBackToLogin;

  const PasswordResetScreen({
    super.key,
    required this.authService,
    required this.onBackToLogin,
  });

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  int _step = 1; // 1 = Request OTP, 2 = Enter OTP + New Password
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  String? _emailErr;
  String? _otpErr;
  String? _passErr;
  String? _confirmErr;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final check = Validators.validateEmail(_emailCtrl.text);
    if (!check.isValid) {
      setState(() => _emailErr = check.error);
      showAppToast(context, message: check.error!, type: ToastType.error);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final msg = await widget.authService.forgotPassword(_emailCtrl.text.trim());
      if (!mounted) return;
      showAppToast(context, message: msg, type: ToastType.success);
      setState(() => _step = 2);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _emailErr = e.message);
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Failed to send reset OTP.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();

    final otp = _otpCtrl.text.trim();
    final passCheck = Validators.validatePassword(_passCtrl.text);
    final confirmCheck =
        Validators.validateConfirmPassword(_passCtrl.text, _confirmCtrl.text);

    if (otp.length != 6 ||
        int.tryParse(otp) == null ||
        !passCheck.isValid ||
        !confirmCheck.isValid) {
      setState(() {
        _otpErr = (otp.length != 6 || int.tryParse(otp) == null)
            ? 'Enter the 6-digit OTP.'
            : null;
        _passErr = passCheck.error;
        _confirmErr = confirmCheck.error;
      });
      showAppToast(
        context,
        message: _otpErr ?? passCheck.error ?? confirmCheck.error!,
        type: ToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final msg = await widget.authService.resetPassword(
        email: _emailCtrl.text.trim(),
        otp: otp,
        newPassword: _passCtrl.text,
      );
      if (!mounted) return;
      showAppToast(context, message: msg, type: ToastType.success);
      widget.onBackToLogin();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _otpErr = e.message);
      showAppToast(context, message: e.message, type: ToastType.error);
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Password reset failed. Please try again.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StructraTopBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primary),
          onPressed: _isLoading
              ? null
              : () {
                  if (_step == 2) {
                    setState(() => _step = 1);
                  } else {
                    widget.onBackToLogin();
                  }
                },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: _step == 1
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const BrandHeader(
                      heading: 'Reset password',
                      description:
                          'Enter your registered email address to receive a password reset OTP.',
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
                      title: 'Send Reset OTP',
                      onPressed: _isLoading ? null : _sendOtp,
                      loading: _isLoading,
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BrandHeader(
                      heading: 'Set new password',
                      description:
                          'Enter the 6-digit OTP sent to ${_emailCtrl.text.trim()} and choose a new password.',
                    ),
                    AuthInput(
                      label: '6-digit OTP Code',
                      placeholder: 'Enter 6-digit code',
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      errorText: _otpErr,
                      onChanged: (_) {
                        if (_otpErr != null) setState(() => _otpErr = null);
                      },
                    ),
                    AuthInput(
                      label: 'New Password',
                      placeholder: 'Enter new strong password',
                      controller: _passCtrl,
                      isPassword: true,
                      errorText: _passErr,
                      onChanged: (_) {
                        if (_passErr != null) setState(() => _passErr = null);
                      },
                    ),
                    AuthInput(
                      label: 'Confirm New Password',
                      placeholder: 'Re-enter new password',
                      controller: _confirmCtrl,
                      isPassword: true,
                      errorText: _confirmErr,
                      onChanged: (_) {
                        if (_confirmErr != null) setState(() => _confirmErr = null);
                      },
                    ),
                    PrimaryButton(
                      title: 'Reset Password',
                      onPressed: _isLoading ? null : _resetPassword,
                      loading: _isLoading,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
