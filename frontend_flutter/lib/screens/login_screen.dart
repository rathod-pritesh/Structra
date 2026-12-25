import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../services/api_client.dart';
import '../state/app_state.dart';
import '../utils/validation.dart';
import '../widgets/structra_widgets.dart';

class LoginScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback onNavigateToRegister;
  final VoidCallback onNavigateToForgotPassword;
  final VoidCallback onLoginSuccess;
  final void Function(String name, String email) onGooglePendingAssignment;

  const LoginScreen({
    super.key,
    required this.appState,
    required this.onNavigateToRegister,
    required this.onNavigateToForgotPassword,
    required this.onLoginSuccess,
    required this.onGooglePendingAssignment,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.appState.sessionExpired) {
        widget.appState.clearSessionExpiredFlag();
        showAppToast(
          context,
          message: 'Your session has expired. Please sign in again.',
          type: ToastType.warning,
        );
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  bool get _busy => _isLoading || _isGoogleLoading;

  Future<void> _handleSignIn() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    final emailCheck = Validators.validateEmail(_emailCtrl.text);
    final passErr =
        _passwordCtrl.text.trim().isEmpty ? 'Password is required to sign in.' : null;

    if (!emailCheck.isValid || passErr != null) {
      setState(() {
        _emailError = emailCheck.error;
        _passwordError = passErr;
      });
      showAppToast(
        context,
        message: emailCheck.error ?? passErr!,
        type: ToastType.error,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.appState.login(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Welcome back, ${widget.appState.currentUser.name}!',
        type: ToastType.success,
      );
      widget.onLoginSuccess();
    } on ApiException catch (e) {
      if (!mounted) return;
      final isPending = e.statusCode == 403 &&
          (e.code == 'PENDING_ROLE_ASSIGNMENT' || e.code == 'PENDING_APPROVAL');
      final message = e.statusCode == 401
          ? 'Invalid email or password.'
          : e.message;
      showAppToast(
        context,
        message: message,
        type: isPending ? ToastType.warning : ToastType.error,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Unable to sign in right now. Please try again.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();

    setState(() => _isGoogleLoading = true);
    try {
      final outcome = await widget.appState.loginWithGoogle();
      if (!mounted) return;

      if (outcome.created && outcome.createdUser != null) {
        showAppToast(
          context,
          message: 'Google registration submitted for Admin review.',
          type: ToastType.success,
        );
        widget.onGooglePendingAssignment(
          outcome.createdUser!.name,
          outcome.createdUser!.email,
        );
      } else {
        showAppToast(
          context,
          message: 'Welcome back, ${widget.appState.currentUser.name}!',
          type: ToastType.success,
        );
        widget.onLoginSuccess();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final isPending = e.statusCode == 403 &&
          (e.code == 'PENDING_ROLE_ASSIGNMENT' || e.code == 'PENDING_APPROVAL');
      showAppToast(
        context,
        message: e.message,
        type: isPending ? ToastType.warning : ToastType.error,
      );
    } catch (_) {
      if (!mounted) return;
      showAppToast(
        context,
        message: 'Google Sign-In failed. Please try again.',
        type: ToastType.error,
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const StructraTopBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandHeader(
                heading: 'Welcome back',
                description: 'Sign in to continue to your Structra workspace.',
              ),
              AuthInput(
                label: 'Email address',
                placeholder: 'Enter your email',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
              AuthInput(
                label: 'Password',
                placeholder: 'Enter your password',
                controller: _passwordCtrl,
                isPassword: true,
                errorText: _passwordError,
                onChanged: (_) {
                  if (_passwordError != null) setState(() => _passwordError = null);
                },
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy ? null : widget.onNavigateToForgotPassword,
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              PrimaryButton(
                title: 'Sign In',
                onPressed: _busy ? null : _handleSignIn,
                loading: _isLoading,
              ),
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
                label: _isGoogleLoading
                    ? 'Signing in with Google...'
                    : 'Continue with Google',
                onPressed: _busy ? () {} : _handleGoogleSignIn,
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Don't have an account? ",
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                  GestureDetector(
                    onTap: _busy ? null : widget.onNavigateToRegister,
                    child: const Text(
                      'Sign up',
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
          ),
        ),
      ),
    );
  }
}
