import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:structra/screens/admin_shell.dart';
import 'package:structra/screens/employee_shell.dart';
import 'package:structra/screens/login_screen.dart';
import 'package:structra/screens/manager_shell.dart';
import 'package:structra/screens/register_screens.dart';
import 'package:structra/services/api_client.dart';
import 'package:structra/services/attendance_service.dart';
import 'package:structra/services/auth_service.dart';
import 'package:structra/services/inventory_service.dart';
import 'package:structra/services/leave_service.dart';
import 'package:structra/services/project_service.dart';
import 'package:structra/services/token_storage.dart';
import 'package:structra/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storageChannel =
      MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final Map<String, String> memoryStorage = {};

  setUp(() {
    memoryStorage.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
      final args = Map<String, dynamic>.from(call.arguments as Map? ?? {});
      switch (call.method) {
        case 'write':
          memoryStorage[args['key'] as String] = args['value'] as String;
          return null;
        case 'read':
          return memoryStorage[args['key'] as String];
        case 'delete':
          memoryStorage.remove(args['key'] as String);
          return null;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, null);
  });

  group('Registration, OTP & Password Reset', () {
    test('handles send-otp, duplicate 409, verify-otp, invalid/429 OTP, register & password reset',
        () async {
      final mockClient = MockClient((req) async {
        final body = req.body.isNotEmpty
            ? jsonDecode(req.body) as Map<String, dynamic>
            : <String, dynamic>{};

        if (req.url.path == '/auth/register/send-otp') {
          if (body['email'] == 'dup@structra.com') {
            return http.Response(
              jsonEncode({'message': 'Email already registered.'}),
              409,
            );
          }
          return http.Response(
            jsonEncode({'message': 'OTP sent to email.'}),
            200,
          );
        }

        if (req.url.path == '/auth/register/verify-otp') {
          if (body['otp'] == '000000') {
            return http.Response(
              jsonEncode({'message': 'Invalid or expired OTP.'}),
              400,
            );
          }
          if (body['otp'] == '999999') {
            return http.Response(
              jsonEncode({'message': 'Maximum OTP attempts exceeded.'}),
              429,
            );
          }
          return http.Response(
            jsonEncode({
              'verificationToken': 'verify-jwt-123',
              'message': 'Email verified successfully.',
            }),
            200,
          );
        }

        if (req.url.path == '/auth/register') {
          expect(body['verificationToken'], 'verify-jwt-123');
          return http.Response(
            jsonEncode({
              'id': 210002,
              'name': body['name'],
              'email': body['email'],
              'role': null,
            }),
            201,
          );
        }

        if (req.url.path == '/auth/forgot-password') {
          return http.Response(
            jsonEncode({'message': 'Password reset OTP sent.'}),
            200,
          );
        }

        if (req.url.path == '/auth/reset-password') {
          expect(body['email'], 'user@structra.com');
          expect(body['otp'], '123456');
          expect(body['newPassword'], 'Password123');
          return http.Response(
            jsonEncode({'message': 'Password reset successfully.'}),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final authService = AuthService(ApiClient(client: mockClient));

      expect(await authService.sendRegisterOtp('user@structra.com'),
          'OTP sent to email.');
      await expectLater(
        () => authService.sendRegisterOtp('dup@structra.com'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      await expectLater(
        () => authService.verifyRegisterOtp(
            email: 'user@structra.com', otp: '000000'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );
      await expectLater(
        () => authService.verifyRegisterOtp(
            email: 'user@structra.com', otp: '999999'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 429),
        ),
      );

      final vToken = await authService.verifyRegisterOtp(
          email: 'user@structra.com', otp: '123456');
      expect(vToken, 'verify-jwt-123');

      final user = await authService.completeRegistration(
        name: 'User Name',
        email: 'user@structra.com',
        password: 'Password123',
        verificationToken: vToken,
      );
      expect(user.id, 210002);
      expect(user.role, isNull);

      expect(await authService.forgotPassword('user@structra.com'),
          'Password reset OTP sent.');
      expect(
        await authService.resetPassword(
          email: 'user@structra.com',
          otp: '123456',
          newPassword: 'Password123',
        ),
        'Password reset successfully.',
      );
    });
  });

  group('Login, Google Auth, Status Codes, Session Restoration & 401 Expiry', () {
    test('login handles 200, 401, and 403 account status codes', () async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/auth/login') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final email = body['email'];
          if (email == 'pending@structra.com') {
            return http.Response(
              jsonEncode({
                'code': 'PENDING_ROLE_ASSIGNMENT',
                'message': 'Awaiting Admin role assignment.',
              }),
              403,
            );
          }
          if (email == 'declined@structra.com') {
            return http.Response(
              jsonEncode({
                'code': 'DECLINED',
                'message': 'Account was declined.',
              }),
              403,
            );
          }
          if (email == 'bad@structra.com') {
            return http.Response(
              jsonEncode({'message': 'Invalid credentials'}),
              401,
            );
          }
          return http.Response(
            jsonEncode({
              'accessToken': 'active-jwt',
              'tokenType': 'Bearer',
              'user': {
                'id': 1,
                'name': 'Admin User',
                'email': email,
                'role': 'ADMIN',
              },
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final tokenStorage = TokenStorage();
      final apiClient = ApiClient(client: mockClient);
      final state = AppState(
        tokenStorage: tokenStorage,
        authServiceOverride: AuthService(apiClient),
        projectServiceOverride: ProjectService(apiClient),
        inventoryServiceOverride: InventoryService(apiClient),
        attendanceServiceOverride: AttendanceService(apiClient),
        leaveServiceOverride: LeaveService(apiClient),
      );

      await expectLater(
        () => state.login(email: 'pending@structra.com', password: 'Password1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'PENDING_ROLE_ASSIGNMENT'),
        ),
      );
      expect(state.isAuthenticated, isFalse);

      await expectLater(
        () =>
            state.login(email: 'declined@structra.com', password: 'Password1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'DECLINED'),
        ),
      );

      await expectLater(
        () => state.login(email: 'bad@structra.com', password: 'Password1'),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );

      await state.login(email: 'admin@structra.com', password: 'Password1');
      expect(state.isAuthenticated, isTrue);
      expect(state.currentUser.role, 'ADMIN');
      expect(await tokenStorage.readToken(), 'active-jwt');
    });

    test('Google auth handles 200 active user vs 201 new pending user without token',
        () async {
      final mockClient = MockClient((req) async {
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        if (body['idToken'] == 'new-google-token') {
          return http.Response(
            jsonEncode({
              'id': 210099,
              'name': 'New Google User',
              'email': 'newgoogle@structra.com',
              'role': null,
            }),
            201,
          );
        }
        return http.Response(
          jsonEncode({
            'accessToken': 'google-active-jwt',
            'tokenType': 'Bearer',
            'user': {
              'id': 210050,
              'name': 'Active Google User',
              'email': 'activegoogle@structra.com',
              'role': 'EMPLOYEE',
            },
          }),
          200,
        );
      });

      final authService = AuthService(ApiClient(client: mockClient));

      final createdOutcome = await authService.googleAuth('new-google-token');
      expect(createdOutcome.created, isTrue);
      expect(createdOutcome.session, isNull);
      expect(createdOutcome.createdUser?.email, 'newgoogle@structra.com');

      final activeOutcome = await authService.googleAuth('active-google-token');
      expect(activeOutcome.created, isFalse);
      expect(activeOutcome.session?.accessToken, 'google-active-jwt');
      expect(activeOutcome.session?.user.role, 'EMPLOYEE');
    });

    test('restores session via /auth/me and clears session once on 401 (but not 403)',
        () async {
      memoryStorage['structra_access_token'] = 'saved-jwt';
      bool tokenExpiredOnServer = false;

      final mockClient = MockClient((req) async {
        if (req.url.path == '/auth/me') {
          return http.Response(
            jsonEncode({
              'id': 1,
              'name': 'Site Manager',
              'email': 'manager@structra.com',
              'role': 'SITE_MANAGER',
            }),
            200,
          );
        }
        if (req.url.path == '/projects') {
          if (tokenExpiredOnServer) {
            return http.Response('', 401);
          }
          return http.Response(jsonEncode([]), 200);
        }
        if (req.url.path == '/approvals/role-assignment-queue') {
          return http.Response('', 403);
        }
        return http.Response('[]', 200);
      });

      final s = AppState(
        tokenStorage: TokenStorage(),
        httpClientOverride: mockClient,
      );

      final restored = await s.restoreSession();
      expect(restored, isTrue);
      expect(s.isAuthenticated, isTrue);
      expect(s.currentUser.role, 'SITE_MANAGER');

      await expectLater(
        () => s.fetchRoleAssignmentQueue(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
      expect(s.isAuthenticated, isTrue);

      tokenExpiredOnServer = true;
      await expectLater(
        () => s.fetchProjects(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401),
        ),
      );
      expect(s.isAuthenticated, isFalse);
      expect(await TokenStorage().readToken(), isNull);
    });
  });

  group('Admin Role Assignment Queue & Role Navigation', () {
    test('fetches queue, assigns EMPLOYEE/SITE_MANAGER, declines, blocks ADMIN, handles 409',
        () async {
      final List<Map<String, dynamic>> queue = [
        {
          'id': 21,
          'name': 'New Worker',
          'email': 'worker@structra.com',
          'createdAt': '2026-12-22T10:00:00',
        },
        {
          'id': 22,
          'name': 'Declined User',
          'email': 'declined@structra.com',
          'createdAt': '2026-12-22T10:05:00',
        },
      ];

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' &&
            req.url.path == '/approvals/role-assignment-queue') {
          return http.Response(jsonEncode(queue), 200);
        }
        if (req.method == 'PATCH' &&
            req.url.path == '/approvals/users/21/assign-role') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['role'], 'EMPLOYEE');
          expect(body['approve'], isTrue);
          queue.removeWhere((u) => u['id'] == 21);
          return http.Response(
            jsonEncode({'message': 'Assigned EMPLOYEE and activated.'}),
            200,
          );
        }
        if (req.method == 'PATCH' &&
            req.url.path == '/approvals/users/22/assign-role') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body.containsKey('role'), isFalse);
          expect(body['approve'], isFalse);
          queue.removeWhere((u) => u['id'] == 22);
          return http.Response(
            jsonEncode({'message': 'User declined.'}),
            200,
          );
        }
        if (req.method == 'PATCH' &&
            req.url.path == '/approvals/users/99/assign-role') {
          return http.Response(
            jsonEncode({'message': 'User is no longer pending.'}),
            409,
          );
        }
        return http.Response('[]', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final state = AppState(
        tokenStorage: TokenStorage(),
        authServiceOverride: AuthService(apiClient),
        projectServiceOverride: ProjectService(apiClient),
        inventoryServiceOverride: InventoryService(apiClient),
        attendanceServiceOverride: AttendanceService(apiClient),
        leaveServiceOverride: LeaveService(apiClient),
      );

      await state.fetchRoleAssignmentQueue();
      expect(state.pendingUsers.length, 2);

      await expectLater(
        () => state.assignUserRole(userId: 21, role: 'ADMIN', approve: true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );

      await state.assignUserRole(userId: 21, role: 'EMPLOYEE', approve: true);
      expect(state.pendingUsers.length, 1);

      await state.assignUserRole(userId: 22, approve: false);
      expect(state.pendingUsers, isEmpty);

      await expectLater(
        () =>
            state.assignUserRole(userId: 99, role: 'SITE_MANAGER', approve: true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
    });

    testWidgets('LoginScreen, RegisterFlowScreen, and role shells render cleanly',
        (tester) async {
      final mockClient = MockClient((_) async => http.Response('[]', 200));
      final apiClient = ApiClient(client: mockClient);
      final state = AppState(
        tokenStorage: TokenStorage(),
        authServiceOverride: AuthService(apiClient),
        projectServiceOverride: ProjectService(apiClient),
        inventoryServiceOverride: InventoryService(apiClient),
        attendanceServiceOverride: AttendanceService(apiClient),
        leaveServiceOverride: LeaveService(apiClient),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(
            appState: state,
            onNavigateToRegister: () {},
            onNavigateToForgotPassword: () {},
            onLoginSuccess: () {},
            onGooglePendingAssignment: (_, _) {},
          ),
        ),
      );
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: RegisterFlowScreen(
            authService: state.authService,
            onBackToLogin: () {},
          ),
        ),
      );
      expect(find.text('Create your account'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(home: AdminShell(appState: state, onLogOut: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('ADMIN EXECUTIVE PORTAL'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(home: ManagerShell(appState: state, onLogOut: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('SITE MANAGER PORTAL'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(home: EmployeeShell(appState: state, onLogOut: () {})),
      );
      await tester.pumpAndSettle();
      expect(find.text('EMPLOYEE PORTAL'), findsOneWidget);
    });
  });
}
