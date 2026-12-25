import 'package:material_ui/material_ui.dart';
import 'constants/app_colors.dart';
import 'state/app_state.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screens.dart';
import 'screens/employee_shell.dart';
import 'screens/manager_shell.dart';
import 'screens/admin_shell.dart';

void main() {
  runApp(const StructraApp());
}

enum _AuthRoute { splash, login, register, registerPending, reset, dashboard }

class StructraApp extends StatefulWidget {
  const StructraApp({super.key});

  @override
  State<StructraApp> createState() => _StructraAppState();
}

class _StructraAppState extends State<StructraApp> {
  final AppState _appState = AppState();
  _AuthRoute _route = _AuthRoute.splash;
  String? _pendingName;
  String? _pendingEmail;

  @override
  void initState() {
    super.initState();
    _appState.addListener(_onAppStateChanged);
  }

  void _onAppStateChanged() {
    if (!mounted) return;
    if (_route == _AuthRoute.dashboard && !_appState.isAuthenticated) {
      setState(() => _route = _AuthRoute.login);
    }
  }

  @override
  void dispose() {
    _appState.removeListener(_onAppStateChanged);
    _appState.dispose();
    super.dispose();
  }

  Future<void> _handleSplashFinish() async {
    final restored = await _appState.restoreSession();
    if (!mounted) return;
    setState(() {
      _route = restored ? _AuthRoute.dashboard : _AuthRoute.login;
    });
  }

  Future<void> _handleLogout() async {
    await _appState.logout();
    if (!mounted) return;
    setState(() => _route = _AuthRoute.login);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Structra',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.card,
          error: AppColors.error,
        ),
        fontFamily: 'Roboto',
      ),
      home: ListenableBuilder(
        listenable: _appState,
        builder: (context, _) {
          switch (_route) {
            case _AuthRoute.splash:
              return SplashScreen(onFinish: _handleSplashFinish);

            case _AuthRoute.login:
              return LoginScreen(
                appState: _appState,
                onNavigateToRegister: () =>
                    setState(() => _route = _AuthRoute.register),
                onNavigateToForgotPassword: () =>
                    setState(() => _route = _AuthRoute.reset),
                onLoginSuccess: () =>
                    setState(() => _route = _AuthRoute.dashboard),
                onGooglePendingAssignment: (name, email) {
                  setState(() {
                    _pendingName = name;
                    _pendingEmail = email;
                    _route = _AuthRoute.registerPending;
                  });
                },
              );

            case _AuthRoute.register:
              return RegisterFlowScreen(
                authService: _appState.authService,
                onBackToLogin: () => setState(() => _route = _AuthRoute.login),
              );

            case _AuthRoute.registerPending:
              return PendingAssignmentScreen(
                name: _pendingName ?? 'User',
                email: _pendingEmail ?? '',
                onBackToLogin: () => setState(() => _route = _AuthRoute.login),
              );

            case _AuthRoute.reset:
              return PasswordResetScreen(
                authService: _appState.authService,
                onBackToLogin: () => setState(() => _route = _AuthRoute.login),
              );

            case _AuthRoute.dashboard:
              if (!_appState.isAuthenticated) {
                return LoginScreen(
                  appState: _appState,
                  onNavigateToRegister: () =>
                      setState(() => _route = _AuthRoute.register),
                  onNavigateToForgotPassword: () =>
                      setState(() => _route = _AuthRoute.reset),
                  onLoginSuccess: () =>
                      setState(() => _route = _AuthRoute.dashboard),
                  onGooglePendingAssignment: (name, email) {
                    setState(() {
                      _pendingName = name;
                      _pendingEmail = email;
                      _route = _AuthRoute.registerPending;
                    });
                  },
                );
              }
              final role = _appState.currentUser.role;
              if (role == 'ADMIN') {
                return AdminShell(
                  appState: _appState,
                  onLogOut: _handleLogout,
                );
              }
              if (role == 'SITE_MANAGER') {
                return ManagerShell(
                  appState: _appState,
                  onLogOut: _handleLogout,
                );
              }
              if (role == 'EMPLOYEE') {
                return EmployeeShell(
                  appState: _appState,
                  onLogOut: _handleLogout,
                );
              }
              return LoginScreen(
                appState: _appState,
                onNavigateToRegister: () =>
                    setState(() => _route = _AuthRoute.register),
                onNavigateToForgotPassword: () =>
                    setState(() => _route = _AuthRoute.reset),
                onLoginSuccess: () =>
                    setState(() => _route = _AuthRoute.dashboard),
                onGooglePendingAssignment: (name, email) {
                  setState(() {
                    _pendingName = name;
                    _pendingEmail = email;
                    _route = _AuthRoute.registerPending;
                  });
                },
              );
          }
        },
      ),
    );
  }
}
