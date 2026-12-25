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
import 'package:structra/services/auth_service.dart';
import 'package:structra/services/project_service.dart';
import 'package:structra/services/token_storage.dart';
import 'package:structra/state/app_state.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? _token;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const secureChannel =
      MethodChannel('plugins.it_nomads.com/flutter_secure_storage');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, null);
  });

  test('1. ProjectDto parses JSON with nullable timestamps safely', () {
    final dto = ProjectDto.fromJson({
      'id': 1,
      'name': 'Navrangpura Commercial Complex',
      'location': 'Navrangpura, Ahmedabad',
      'progress': 35,
      'status': 'In Progress',
      'deadline': 'Dec 2027',
      'createdBy': 210002,
      'createdAt': '2026-12-18T11:26:25.47589',
      'updatedAt': null,
    });

    expect(dto.id, 1);
    expect(dto.name, 'Navrangpura Commercial Complex');
    expect(dto.location, 'Navrangpura, Ahmedabad');
    expect(dto.progress, 35);
    expect(dto.status, 'In Progress');
    expect(dto.deadline, 'Dec 2027');
    expect(dto.createdBy, 210002);
    expect(dto.createdAt, isNotNull);
    expect(dto.updatedAt, isNull);
  });

  test('2. ProjectInventorySummaryDto parses materialsUsed and recentLogs', () {
    final summary = ProjectInventorySummaryDto.fromJson({
      'projectId': 1,
      'projectName': 'Navrangpura Commercial Complex',
      'materialsUsed': [
        {
          'materialId': 1,
          'materialName': 'UltraTech PPC Cement (50kg)',
          'sku': 'CEM-50',
          'category': 'Masonry',
          'unit': 'Bags',
          'totalQuantityUsed': 10.0,
        },
      ],
      'recentLogs': [
        {
          'id': 30001,
          'materialId': 1,
          'materialName': 'UltraTech PPC Cement (50kg)',
          'quantity': 10.0,
          'unit': 'Bags',
          'projectId': 1,
          'projectName': 'Navrangpura Commercial Complex',
          'purpose': 'First floor column concreting',
          'loggedBy': 210002,
          'loggedByName': 'Rathod Pritesh',
          'createdAt': '2026-12-18T11:26:25.47589',
        },
      ],
    });

    expect(summary.projectId, 1);
    expect(summary.materialsUsed.length, 1);
    expect(summary.materialsUsed.first.totalQuantityUsed, 10.0);
    expect(summary.recentLogs.length, 1);
    expect(summary.recentLogs.first.loggedByName, 'Rathod Pritesh');
  });

  test('3 & 4. fetchProjects handles empty list and avoids duplicates on refresh',
      () async {
    int callCount = 0;
    final mockHttp = MockClient((req) async {
      callCount++;
      if (callCount == 1) {
        return http.Response('[]', 200);
      }
      return http.Response(
        jsonEncode([
          {
            'id': 10,
            'name': 'SG Highway Tower',
            'location': 'Bodakdev, Ahmedabad',
            'progress': 20,
            'status': 'On Schedule',
            'deadline': 'Jan 2028',
          },
        ]),
        200,
      );
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
    );

    await state.fetchProjects();
    expect(state.projects, isEmpty);

    await state.fetchProjects();
    expect(state.projects.length, 1);

    await state.fetchProjects();
    expect(state.projects.length, 1);
  });

  test('5 & 6. createProject validates inputs and omits category field', () async {
    Map<String, dynamic>? capturedBody;
    final mockHttp = MockClient((req) async {
      capturedBody = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'id': 55,
          'name': capturedBody!['name'],
          'location': capturedBody!['location'],
          'progress': 5,
          'status': 'In Progress',
          'deadline': capturedBody!['deadline'] ?? 'TBD',
        }),
        201,
      );
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
    );

    expect(
      () => state.createProject(name: '   ', location: 'Ahmedabad'),
      throwsA(isA<ApiException>()),
    );
    expect(
      () => state.createProject(name: 'Site A', location: '  '),
      throwsA(isA<ApiException>()),
    );

    final created = await state.createProject(
      name: 'Gift City Hub',
      location: 'Gandhinagar',
      deadline: 'Nov 2027',
    );

    expect(created.id, 55);
    expect(capturedBody!.containsKey('category'), isFalse);
    expect(state.projects.first.name, 'Gift City Hub');
  });

  test('7. updateProject sends only changed fields in PATCH body', () async {
    Map<String, dynamic>? patchBody;
    final mockHttp = MockClient((req) async {
      if (req.method == 'GET') {
        return http.Response(
          jsonEncode([
            {
              'id': 7,
              'name': 'Riverfront Plaza',
              'location': 'Ashram Road, Ahmedabad',
              'progress': 10,
              'status': 'In Progress',
              'deadline': 'Oct 2027',
            },
          ]),
          200,
        );
      }
      patchBody = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'id': 7,
          'name': 'Riverfront Plaza',
          'location': 'Ashram Road, Ahmedabad',
          'progress': 65,
          'status': 'Near Completion',
          'deadline': 'Oct 2027',
        }),
        200,
      );
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
    );

    await state.fetchProjects();
    await state.updateProject(
      id: 7,
      progress: 65,
      status: 'Near Completion',
    );

    expect(patchBody, {'progress': 65, 'status': 'Near Completion'});
    expect(state.projects.first.progress, 65);
    expect(state.projects.first.status, 'Near Completion');
  });

  test('8 & 9. fetchProjectInventory handles empty summary and 404 error state',
      () async {
    int mode = 0;
    final mockHttp = MockClient((req) async {
      if (mode == 0) {
        return http.Response(
          jsonEncode({
            'projectId': 1,
            'projectName': 'Empty Site',
            'materialsUsed': [],
            'recentLogs': [],
          }),
          200,
        );
      }
      return http.Response('', 404);
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
    );

    await state.fetchProjectInventory(1);
    expect(state.selectedProjectInventory, isNotNull);
    expect(state.selectedProjectInventory!.materialsUsed, isEmpty);
    expect(state.projectInventoryError, isNull);

    mode = 1;
    await state.fetchProjectInventory(999);
    expect(state.selectedProjectInventory, isNull);
    expect(state.projectInventoryError, isNotNull);
  });

  testWidgets('10a. ManagerShell renders project cards with Update and New Site',
      (tester) async {
    final mockHttp = MockClient((req) async {
      if (req.url.path == '/projects') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'name': 'Manager Site One',
              'location': 'Ahmedabad',
              'progress': 40,
              'status': 'On Schedule',
              'deadline': 'Dec 2027',
            },
          ]),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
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
        matching: find.text('Projects'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Manager Site One'), findsOneWidget);
    expect(find.text('New Site'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
  });

  testWidgets('10b. AdminShell renders read-only projects without New or Update',
      (tester) async {
    final mockHttp = MockClient((req) async {
      if (req.url.path == '/projects') {
        return http.Response(
          jsonEncode([
            {
              'id': 2,
              'name': 'Admin ReadOnly Site',
              'location': 'Gandhinagar',
              'progress': 80,
              'status': 'Near Completion',
              'deadline': 'Mar 2027',
            },
          ]),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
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
        matching: find.text('Projects'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin ReadOnly Site'), findsOneWidget);
    expect(find.text('New Site'), findsNothing);
    expect(find.text('Update'), findsNothing);
  });

  testWidgets('10c. EmployeeShell never calls /projects', (tester) async {
    bool calledProjects = false;
    final mockHttp = MockClient((req) async {
      if (req.url.path.startsWith('/projects')) {
        calledProjects = true;
      }
      return http.Response('[]', 200);
    });

    final api = ApiClient(client: mockHttp);
    final state = AppState(
      tokenStorage: _InMemoryTokenStorage(),
      authServiceOverride: AuthService(api),
      projectServiceOverride: ProjectService(api),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: EmployeeShell(appState: state, onLogOut: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(calledProjects, isFalse);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Leave'), findsOneWidget);
  });
}
