import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:structra/screens/admin_shell.dart';
import 'package:structra/screens/manager_shell.dart';
import 'package:structra/services/api_client.dart';
import 'package:structra/services/report_service.dart';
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

  group('ProjectReportDto parsing', () {
    test('parses report metadata and formats size cleanly', () {
      final dto = ProjectReportDto.fromJson({
        'id': 7,
        'projectId': null,
        'projectName': null,
        'title': 'Weekly Safety Inspection',
        'fileName': 'safety_week1.pdf',
        'fileType': 'PDF',
        'fileSize': 2048,
        'uploadedBy': 210002,
        'uploadedByName': 'Site Manager',
        'createdAt': '2026-12-24T09:50:00',
      });

      expect(dto.id, 7);
      expect(dto.projectId, isNull);
      expect(dto.projectName, isNull);
      expect(dto.fileType, 'PDF');
      expect(dto.formattedSize, '2.0 KB');
      expect(dto.createdAt, isNotNull);
    });
  });

  group('ReportService & AppState integration', () {
    test('fetches, filters by project, uploads multipart, downloads bytes, and clears on logout',
        () async {
      final List<String> requests = [];

      final mockClient = MockClient((req) async {
        requests.add(
            '${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''}');

        if (req.method == 'GET' && req.url.path == '/reports') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'projectId': 10,
                'projectName': 'Tower A',
                'title': 'Concrete Test Report',
                'fileName': 'concrete.pdf',
                'fileType': 'PDF',
                'fileSize': 1024,
                'uploadedBy': 2,
                'uploadedByName': 'Manager One',
                'createdAt': '2026-12-24T09:00:00',
              }
            ]),
            200,
          );
        }

        if (req.method == 'POST' && req.url.path == '/reports') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          expect(req.headers['content-type'], contains('multipart/form-data'));
          return http.Response(
            jsonEncode({
              'id': 2,
              'projectId': 10,
              'projectName': 'Tower A',
              'title': 'Foundation Audit',
              'fileName': 'audit.docx',
              'fileType': 'DOCX',
              'fileSize': 4,
              'uploadedBy': 2,
              'uploadedByName': 'Manager One',
              'createdAt': '2026-12-24T10:00:00',
            }),
            201,
          );
        }

        if (req.method == 'GET' && req.url.path == '/reports/2/download') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          return http.Response.bytes([1, 2, 3, 4], 200);
        }

        return http.Response('[]', 200);
      });

      memoryStorage['structra_access_token'] = 'test-jwt';
      final apiClient = ApiClient(
        client: mockClient,
        tokenProvider: () async => memoryStorage['structra_access_token'],
      );
      final state = AppState(
        tokenStorage: TokenStorage(),
        reportServiceOverride: ReportService(apiClient),
      );

      await state.fetchReports();
      expect(state.reports.length, 1);
      expect(requests.contains('GET /reports'), isTrue);

      await state.fetchReports(projectId: 10);
      expect(requests.contains('GET /reports?projectId=10'), isTrue);

      final uploaded = await state.uploadReport(
        title: 'Foundation Audit',
        projectId: 10,
        fileName: 'audit.docx',
        fileBytes: Uint8List.fromList([1, 2, 3, 4]),
      );
      expect(uploaded.id, 2);
      expect(state.reports.length, 2);

      final bytes = await state.downloadReportBytes(2);
      expect(bytes, Uint8List.fromList([1, 2, 3, 4]));

      await state.logout();
      expect(state.reports, isEmpty);
      expect(state.selectedReportProjectId, isNull);
    });
  });

  group('Report UI (Manager upload vs Admin read-only)', () {
    testWidgets('ManagerShell shows Upload Report and report cards',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/reports') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'projectId': null,
                'projectName': null,
                'title': 'Site Safety PDF',
                'fileName': 'safety.pdf',
                'fileType': 'PDF',
                'fileSize': 5120,
                'uploadedBy': 2,
                'uploadedByName': 'Manager One',
                'createdAt': '2026-12-24T10:00:00',
              }
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      });

      final state = AppState(
        tokenStorage: TokenStorage(),
        httpClientOverride: mockClient,
      );

      await tester.pumpWidget(
        MaterialApp(home: ManagerShell(appState: state, onLogOut: () {})),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Projects'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project Reports'), findsOneWidget);
      expect(find.text('Upload Report'), findsOneWidget);
      expect(find.text('Site Safety PDF'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('AdminShell Overviews tab shows read-only reports without Upload',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/reports') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'projectId': null,
                'projectName': null,
                'title': 'Site Safety PDF',
                'fileName': 'safety.pdf',
                'fileType': 'PDF',
                'fileSize': 5120,
                'uploadedBy': 2,
                'uploadedByName': 'Manager One',
                'createdAt': '2026-12-24T10:00:00',
              }
            ]),
            200,
          );
        }
        return http.Response('[]', 200);
      });

      final state = AppState(
        tokenStorage: TokenStorage(),
        httpClientOverride: mockClient,
      );

      await tester.pumpWidget(
        MaterialApp(home: AdminShell(appState: state, onLogOut: () {})),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Overviews'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Project Reports'), findsOneWidget);
      expect(find.text('Site Safety PDF'), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      expect(find.text('Upload Report'), findsNothing);
    });
  });
}
