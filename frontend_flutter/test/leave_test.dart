import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:structra/screens/employee_shell.dart';
import 'package:structra/screens/manager_shell.dart';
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

  group('LeaveRequestDto parsing', () {
    test('parses nullable reviewedBy and reviewedAt fields safely', () {
      final pending = LeaveRequestDto.fromJson({
        'id': 1,
        'employeeName': 'Pritesh Rathod',
        'employeeEmail': 'employee@example.com',
        'leaveType': 'Sick Leave',
        'fromDate': '2026-12-23',
        'toDate': '2026-12-24',
        'reason': 'Fever',
        'status': 'PENDING',
        'appliedAt': '2026-12-22T10:15:00',
        'reviewedBy': null,
        'reviewedAt': null,
      });

      expect(pending.id, 1);
      expect(pending.isPending, isTrue);
      expect(pending.reviewedBy, isNull);
      expect(pending.reviewedAt, isNull);
      expect(formatIsoDate(pending.fromDate), '2026-12-23');
      expect(formatIsoDate(pending.toDate), '2026-12-24');

      final reviewed = LeaveRequestDto.fromJson({
        'id': 2,
        'employeeName': 'Pritesh Rathod',
        'employeeEmail': 'employee@example.com',
        'leaveType': 'Casual Leave',
        'fromDate': '2026-12-25',
        'toDate': '2026-12-26',
        'reason': 'Family event',
        'status': 'APPROVED',
        'appliedAt': '2026-12-22T10:15:00',
        'reviewedBy': 210001,
        'reviewedAt': '2026-12-22T11:00:00',
      });

      expect(reviewed.isApproved, isTrue);
      expect(reviewed.reviewedBy, 210001);
      expect(reviewed.reviewedAt, isNotNull);
    });
  });

  group('LeaveService & AppState integration', () {
    test(
        'applies, fetches my/all/filtered leaves, approves/rejects without body, handles 400/403/404/409, prevents duplicates',
        () async {
      final List<String> requests = [];

      final mockClient = MockClient((req) async {
        requests.add(
            '${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''}');

        if (req.method == 'POST' && req.url.path == '/leaves') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(
            body.keys.toSet(),
            {'leaveType', 'fromDate', 'toDate', 'reason'},
          );
          if (body['reason'] == 'BAD_REQUEST') {
            return http.Response(
              jsonEncode({'message': 'toDate must be >= fromDate'}),
              400,
            );
          }
          expect(body['fromDate'], '2026-12-23');
          expect(body['toDate'], '2026-12-25');
          return http.Response(
            jsonEncode({
              'id': 11,
              'employeeName': 'Pritesh Rathod',
              'employeeEmail': 'employee@example.com',
              'leaveType': body['leaveType'],
              'fromDate': body['fromDate'],
              'toDate': body['toDate'],
              'reason': body['reason'],
              'status': 'PENDING',
              'appliedAt': '2026-12-22T10:30:00',
              'reviewedBy': null,
              'reviewedAt': null,
            }),
            201,
          );
        }

        if (req.method == 'GET' && req.url.path == '/leaves/my') {
          return http.Response(
            jsonEncode([
              {
                'id': 11,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'employee@example.com',
                'leaveType': 'Sick Leave',
                'fromDate': '2026-12-23',
                'toDate': '2026-12-25',
                'reason': 'Medical rest',
                'status': 'PENDING',
                'appliedAt': '2026-12-22T10:30:00',
                'reviewedBy': null,
                'reviewedAt': null,
              }
            ]),
            200,
          );
        }

        if (req.method == 'GET' && req.url.path == '/leaves') {
          final status = req.url.queryParameters['status'];
          if (status == 'PENDING') {
            return http.Response(
              jsonEncode([
                {
                  'id': 11,
                  'employeeName': 'Pritesh Rathod',
                  'employeeEmail': 'employee@example.com',
                  'leaveType': 'Sick Leave',
                  'fromDate': '2026-12-23',
                  'toDate': '2026-12-25',
                  'reason': 'Medical rest',
                  'status': 'PENDING',
                  'appliedAt': '2026-12-22T10:30:00',
                  'reviewedBy': null,
                  'reviewedAt': null,
                }
              ]),
              200,
            );
          }
          return http.Response(
            jsonEncode([
              {
                'id': 11,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'employee@example.com',
                'leaveType': 'Sick Leave',
                'fromDate': '2026-12-23',
                'toDate': '2026-12-25',
                'reason': 'Medical rest',
                'status': 'PENDING',
                'appliedAt': '2026-12-22T10:30:00',
                'reviewedBy': null,
                'reviewedAt': null,
              },
              {
                'id': 12,
                'employeeName': 'Aarav Patel',
                'employeeEmail': 'aarav@example.com',
                'leaveType': 'Casual Leave',
                'fromDate': '2026-12-28',
                'toDate': '2026-12-29',
                'reason': 'Personal',
                'status': 'PENDING',
                'appliedAt': '2026-12-22T09:00:00',
                'reviewedBy': null,
                'reviewedAt': null,
              }
            ]),
            200,
          );
        }

        if (req.method == 'PATCH' && req.url.path == '/leaves/11/approve') {
          expect(req.body, isEmpty);
          return http.Response(
            jsonEncode({
              'id': 11,
              'employeeName': 'Pritesh Rathod',
              'employeeEmail': 'employee@example.com',
              'leaveType': 'Sick Leave',
              'fromDate': '2026-12-23',
              'toDate': '2026-12-25',
              'reason': 'Medical rest',
              'status': 'APPROVED',
              'appliedAt': '2026-12-22T10:30:00',
              'reviewedBy': 210001,
              'reviewedAt': '2026-12-22T12:00:00',
            }),
            200,
          );
        }

        if (req.method == 'PATCH' && req.url.path == '/leaves/12/reject') {
          expect(req.body, isEmpty);
          return http.Response(
            jsonEncode({
              'id': 12,
              'employeeName': 'Aarav Patel',
              'employeeEmail': 'aarav@example.com',
              'leaveType': 'Casual Leave',
              'fromDate': '2026-12-28',
              'toDate': '2026-12-29',
              'reason': 'Personal',
              'status': 'REJECTED',
              'appliedAt': '2026-12-22T09:00:00',
              'reviewedBy': 210001,
              'reviewedAt': '2026-12-22T12:05:00',
            }),
            200,
          );
        }

        if (req.method == 'PATCH' && req.url.path == '/leaves/403/approve') {
          return http.Response('', 403);
        }
        if (req.method == 'PATCH' && req.url.path == '/leaves/404/approve') {
          return http.Response('', 404);
        }
        if (req.method == 'PATCH' && req.url.path == '/leaves/409/reject') {
          return http.Response('', 409);
        }

        return http.Response('Not found', 404);
      });

      final apiClient = ApiClient(
        client: mockClient,
        tokenProvider: () async => 'test-jwt',
      );
      final state = AppState(
        tokenStorage: TokenStorage(),
        authServiceOverride: AuthService(apiClient),
        projectServiceOverride: ProjectService(apiClient),
        inventoryServiceOverride: InventoryService(apiClient),
        attendanceServiceOverride: AttendanceService(apiClient),
        leaveServiceOverride: LeaveService(apiClient),
      );

      final created = await state.applyLeave(
        leaveType: 'Sick Leave',
        fromDate: DateTime(2026, 12, 23),
        toDate: DateTime(2026, 12, 25),
        reason: 'Medical rest',
      );
      expect(created.id, 11);
      expect(created.status, 'PENDING');
      expect(state.leaveRequests.length, 1);

      await expectLater(
        () => state.applyLeave(
          leaveType: 'Sick Leave',
          fromDate: DateTime(2026, 12, 25),
          toDate: DateTime(2026, 12, 23),
          reason: 'BAD_REQUEST',
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 400),
        ),
      );

      await state.fetchMyLeaves();
      expect(state.leaveRequests.length, 1);
      expect(requests.contains('GET /leaves/my'), isTrue);

      await state.fetchAllLeaves();
      expect(state.allLeaveRequests.length, 2);

      await state.fetchAllLeaves(status: 'PENDING');
      expect(requests.contains('GET /leaves?status=PENDING'), isTrue);

      await state.fetchAllLeaves();
      final approved = await state.reviewLeave(11, true);
      expect(approved.status, 'APPROVED');
      expect(
          state.allLeaveRequests.firstWhere((l) => l.id == 11).status, 'APPROVED');

      final rejected = await state.reviewLeave(12, false);
      expect(rejected.status, 'REJECTED');
      expect(
          state.allLeaveRequests.firstWhere((l) => l.id == 12).status, 'REJECTED');

      await expectLater(
        () => state.reviewLeave(403, true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
      await expectLater(
        () => state.reviewLeave(404, true),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
      await expectLater(
        () => state.reviewLeave(409, false),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      state.isApplyingLeave = true;
      await expectLater(
        () => state.applyLeave(
          leaveType: 'Sick Leave',
          fromDate: DateTime(2026, 12, 23),
          toDate: DateTime(2026, 12, 24),
          reason: 'Dup',
        ),
        throwsA(isA<ApiException>()),
      );
      state.isApplyingLeave = false;

      await state.logout();
      expect(state.leaveRequests, isEmpty);
      expect(state.allLeaveRequests, isEmpty);
      expect(state.leavesError, isNull);
    });
  });

  group('Leave UI (EmployeeShell & ManagerShell)', () {
    testWidgets('EmployeeShell Leave tab displays backend leave requests',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/leaves/my') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'employeeName': 'Test Employee',
                'employeeEmail': 'emp@structra.com',
                'leaveType': 'Sick Leave',
                'fromDate': '2026-12-23',
                'toDate': '2026-12-24',
                'reason': 'Doctor visit',
                'status': 'PENDING',
                'appliedAt': '2026-12-22T10:00:00',
                'reviewedBy': null,
                'reviewedAt': null,
              }
            ]),
            200,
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

      await tester.pumpWidget(
        MaterialApp(
          home: EmployeeShell(appState: state, onLogOut: () {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Leave'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sick Leave'), findsOneWidget);
      expect(find.text('Doctor visit'), findsOneWidget);
      expect(find.text('PENDING'), findsOneWidget);
    });

    testWidgets(
        'ManagerShell Team tab filters leaves and confirms before approving',
        (tester) async {
      bool approvedCalled = false;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/leaves') {
          return http.Response(
            jsonEncode([
              {
                'id': 5,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'pritesh@structra.com',
                'leaveType': 'Casual Leave',
                'fromDate': '2026-12-24',
                'toDate': '2026-12-25',
                'reason': 'Family travel',
                'status': 'PENDING',
                'appliedAt': '2026-12-22T09:00:00',
                'reviewedBy': null,
                'reviewedAt': null,
              }
            ]),
            200,
          );
        }
        if (req.method == 'PATCH' && req.url.path == '/leaves/5/approve') {
          approvedCalled = true;
          expect(req.body, isEmpty);
          return http.Response(
            jsonEncode({
              'id': 5,
              'employeeName': 'Pritesh Rathod',
              'employeeEmail': 'pritesh@structra.com',
              'leaveType': 'Casual Leave',
              'fromDate': '2026-12-24',
              'toDate': '2026-12-25',
              'reason': 'Family travel',
              'status': 'APPROVED',
              'appliedAt': '2026-12-22T09:00:00',
              'reviewedBy': 210001,
              'reviewedAt': '2026-12-22T12:00:00',
            }),
            200,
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

      await tester.pumpWidget(
        MaterialApp(
          home: AnimatedBuilder(
            animation: state,
            builder: (_, _) =>
                ManagerShell(appState: state, onLogOut: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Team'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pritesh Rathod • Casual Leave'), findsOneWidget);
      expect(find.text('PENDING'), findsNWidgets(2));

      await tester.tap(find.text('Approve ✓'));
      await tester.pumpAndSettle();

      expect(find.text('Approve Leave Request?'), findsOneWidget);
      expect(approvedCalled, isFalse);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(approvedCalled, isTrue);
      expect(state.allLeaveRequests.first.status, 'APPROVED');
    });
  });
}
