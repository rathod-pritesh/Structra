import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:structra/screens/admin_shell.dart';
import 'package:structra/screens/employee_shell.dart';
import 'package:structra/screens/manager_shell.dart';
import 'package:structra/services/api_client.dart';
import 'package:structra/services/attendance_service.dart';
import 'package:structra/services/auth_service.dart';
import 'package:structra/services/inventory_service.dart';
import 'package:structra/services/project_service.dart';
import 'package:structra/services/token_storage.dart';
import 'package:structra/state/app_state.dart';

String _todayIso() {
  final now = DateTime.now();
  final mm = now.month.toString().padLeft(2, '0');
  final dd = now.day.toString().padLeft(2, '0');
  return '${now.year}-$mm-$dd';
}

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

  group('AttendanceRecordDto parsing & helpers', () {
    test('parses JSON with nullable checkOutTime and calculates local duration',
        () {
      final checkedIn = AttendanceRecordDto.fromJson({
        'id': 1,
        'employeeName': 'Pritesh Rathod',
        'employeeEmail': 'employee@example.com',
        'date': '2026-12-17',
        'checkInTime': '11:47:26',
        'checkOutTime': null,
        'status': 'PRESENT',
      });

      expect(checkedIn.id, 1);
      expect(checkedIn.employeeName, 'Pritesh Rathod');
      expect(checkedIn.employeeEmail, 'employee@example.com');
      expect(checkedIn.date, '2026-12-17');
      expect(checkedIn.checkInTime, '11:47:26');
      expect(checkedIn.checkOutTime, isNull);
      expect(checkedIn.isCheckedOut, isFalse);
      expect(checkedIn.localDurationText, isNull);

      final completed = AttendanceRecordDto.fromJson({
        'id': 1,
        'employeeName': 'Pritesh Rathod',
        'employeeEmail': 'employee@example.com',
        'date': '2026-12-17',
        'checkInTime': '09:00:00',
        'checkOutTime': '17:30:00',
        'status': 'PRESENT',
      });

      expect(completed.isCheckedOut, isTrue);
      expect(completed.localDurationText, '8h 30m');

      final overnight = AttendanceRecordDto.fromJson({
        'id': 2,
        'employeeName': 'Pritesh Rathod',
        'employeeEmail': 'employee@example.com',
        'date': '2026-12-17',
        'checkInTime': '22:00:00',
        'checkOutTime': '06:00:00',
        'status': 'PRESENT',
      });
      expect(overnight.localDurationText, isNull);
    });
  });

  group('AttendanceService & AppState integration', () {
    test('handles check-in, check-out, empty lists, ISO date matching & logout',
        () async {
      final today = _todayIso();
      bool checkedInOnServer = false;
      bool checkedOutOnServer = false;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/attendance/my') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          if (!checkedInOnServer) {
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response(
            jsonEncode([
              {
                'id': 10,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'employee@example.com',
                'date': today,
                'checkInTime': '09:15:00',
                'checkOutTime': checkedOutOnServer ? '18:00:00' : null,
                'status': 'PRESENT',
              }
            ]),
            200,
          );
        }

        if (req.method == 'POST' && req.url.path == '/attendance/check-in') {
          expect(req.body, isEmpty);
          if (checkedInOnServer) {
            return http.Response('', 409);
          }
          checkedInOnServer = true;
          return http.Response(
            jsonEncode({
              'id': 10,
              'employeeName': 'Pritesh Rathod',
              'employeeEmail': 'employee@example.com',
              'date': today,
              'checkInTime': '09:15:00',
              'checkOutTime': null,
              'status': 'PRESENT',
            }),
            201,
          );
        }

        if (req.method == 'PATCH' && req.url.path == '/attendance/check-out') {
          expect(req.body, isEmpty);
          if (!checkedInOnServer) {
            return http.Response('', 404);
          }
          if (checkedOutOnServer) {
            return http.Response('', 409);
          }
          checkedOutOnServer = true;
          return http.Response(
            jsonEncode({
              'id': 10,
              'employeeName': 'Pritesh Rathod',
              'employeeEmail': 'employee@example.com',
              'date': today,
              'checkInTime': '09:15:00',
              'checkOutTime': '18:00:00',
              'status': 'PRESENT',
            }),
            200,
          );
        }

        if (req.method == 'GET' && req.url.path == '/attendance') {
          return http.Response(
            jsonEncode([
              {
                'id': 10,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'employee@example.com',
                'date': today,
                'checkInTime': '09:15:00',
                'checkOutTime': '18:00:00',
                'status': 'PRESENT',
              }
            ]),
            200,
          );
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
      );

      await state.fetchMyAttendance();
      expect(state.attendanceRecords, isEmpty);
      expect(state.todayEmployeeAttendance, isNull);

      await expectLater(
        () => state.checkOut(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );

      final created = await state.checkIn();
      expect(created.id, 10);
      expect(created.date, today);
      expect(state.attendanceRecords.length, 1);
      expect(state.todayEmployeeAttendance?.id, 10);

      await expectLater(
        () => state.checkIn(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );
      expect(state.attendanceRecords.length, 1);

      final updated = await state.checkOut();
      expect(updated.checkOutTime, '18:00:00');
      expect(state.todayEmployeeAttendance?.isCheckedOut, isTrue);

      await expectLater(
        () => state.checkOut(),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409),
        ),
      );

      await state.fetchAllAttendance();
      expect(state.allAttendanceRecords.length, 1);

      await state.logout();
      expect(state.attendanceRecords, isEmpty);
      expect(state.allAttendanceRecords, isEmpty);
      expect(state.attendanceError, isNull);
    });
  });

  group('Attendance UI (Employee, Manager, Admin)', () {
    testWidgets('EmployeeShell loads attendance and performs check-in/out',
        (tester) async {
      final today = _todayIso();
      bool checkedIn = false;
      bool checkedOut = false;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/attendance/my') {
          if (!checkedIn) return http.Response('[]', 200);
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'employeeName': 'Test Employee',
                'employeeEmail': 'emp@structra.com',
                'date': today,
                'checkInTime': '10:00:00',
                'checkOutTime': checkedOut ? '18:00:00' : null,
                'status': 'PRESENT',
              }
            ]),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path == '/attendance/check-in') {
          checkedIn = true;
          return http.Response(
            jsonEncode({
              'id': 1,
              'employeeName': 'Test Employee',
              'employeeEmail': 'emp@structra.com',
              'date': today,
              'checkInTime': '10:00:00',
              'checkOutTime': null,
              'status': 'PRESENT',
            }),
            201,
          );
        }
        if (req.method == 'PATCH' && req.url.path == '/attendance/check-out') {
          checkedOut = true;
          return http.Response(
            jsonEncode({
              'id': 1,
              'employeeName': 'Test Employee',
              'employeeEmail': 'emp@structra.com',
              'date': today,
              'checkInTime': '10:00:00',
              'checkOutTime': '18:00:00',
              'status': 'PRESENT',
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
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AnimatedBuilder(
            animation: state,
            builder: (_, _) =>
                EmployeeShell(appState: state, onLogOut: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not Marked'), findsOneWidget);
      expect(find.text('Mark Check-In ✓'), findsOneWidget);

      await tester.tap(find.text('Mark Check-In ✓'));
      await tester.pumpAndSettle();

      expect(find.text('Checked In ✓'), findsOneWidget);
      expect(find.text('Mark Check-Out →'), findsOneWidget);
      expect(find.text('PRESENT'), findsOneWidget);

      await tester.tap(find.text('Mark Check-Out →'));
      await tester.pumpAndSettle();

      expect(find.text('Checked Out'), findsOneWidget);
      expect(find.text('Attendance Completed Today ✓'), findsOneWidget);
    });

    testWidgets('ManagerShell Team tab shows global attendance log (read-only)',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/attendance') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'pritesh@structra.com',
                'date': '2026-12-22',
                'checkInTime': '09:05:00',
                'checkOutTime': null,
                'status': 'PRESENT',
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
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ManagerShell(appState: state, onLogOut: () {}),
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

      expect(find.text('Employee Attendance Log'), findsOneWidget);
      expect(find.text('Pritesh Rathod'), findsOneWidget);
      expect(find.text('pritesh@structra.com'), findsOneWidget);
      expect(find.text('PRESENT'), findsOneWidget);
      expect(find.text('Mark Check-In ✓'), findsNothing);
      expect(find.text('Mark Check-Out →'), findsNothing);
    });

    testWidgets('AdminShell Overviews tab shows read-only attendance overview',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/attendance') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'employeeName': 'Pritesh Rathod',
                'employeeEmail': 'pritesh@structra.com',
                'date': '2026-12-22',
                'checkInTime': '09:05:00',
                'checkOutTime': '17:45:00',
                'status': 'PRESENT',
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
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AdminShell(appState: state, onLogOut: () {}),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Overviews'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Employee Attendance Overview'), findsOneWidget);
      expect(find.text('Pritesh Rathod'), findsOneWidget);
      expect(find.text('pritesh@structra.com'), findsOneWidget);
      expect(find.text('PRESENT'), findsOneWidget);
      expect(find.text('Mark Check-In ✓'), findsNothing);
      expect(find.text('Mark Check-Out →'), findsNothing);
    });
  });
}
