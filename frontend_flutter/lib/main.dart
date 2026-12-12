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

enum _AuthRoute { splash, login, register, reset, dashboard }

class StructraApp extends StatefulWidget {
  const StructraApp({super.key});

  @override
  State<StructraApp> createState() => _StructraAppState();
}

class _StructraAppState extends State<StructraApp> {
  final AppState _appState = AppState();
  _AuthRoute _route = _AuthRoute.splash;

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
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
              return SplashScreen(
                onFinish: () => setState(() => _route = _AuthRoute.login),
              );

            case _AuthRoute.login:
              return LoginScreen(
                onNavigateToRegister: () =>
                    setState(() => _route = _AuthRoute.register),
                onNavigateToForgotPassword: () =>
                    setState(() => _route = _AuthRoute.reset),
                onLoginSuccess: ({
                  required String name,
                  required String email,
                  required String role,
                  required String initials,
                }) {
                  _appState.loginUser(
                    name: name,
                    email: email,
                    role: role,
                    initials: initials,
                  );
                  setState(() => _route = _AuthRoute.dashboard);
                },
              );

            case _AuthRoute.register:
              return RegisterFlowScreen(
                onBackToLogin: () => setState(() => _route = _AuthRoute.login),
                onRegistrationSubmitted: ({
                  required String name,
                  required String email,
                }) {
                  _appState.addPendingSignup(
                    name: name,
                    email: email,
                  );
                },
              );

            case _AuthRoute.reset:
              return PasswordResetScreen(
                onBackToLogin: () => setState(() => _route = _AuthRoute.login),
              );

            case _AuthRoute.dashboard:
              final role = _appState.currentUser.role;
              void handleLogOut() => setState(() => _route = _AuthRoute.login);

              if (role == 'Admin') {
                return AdminShell(appState: _appState, onLogOut: handleLogOut);
              }
              if (role == 'Site Manager') {
                return ManagerShell(appState: _appState, onLogOut: handleLogOut);
              }
              return EmployeeShell(appState: _appState, onLogOut: handleLogOut);
          }
        },
      ),
    );
  }
}
