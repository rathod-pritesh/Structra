import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:structra/screens/admin_shell.dart';
import 'package:structra/screens/manager_shell.dart';
import 'package:structra/services/api_client.dart';
import 'package:structra/services/auth_service.dart';
import 'package:structra/services/inventory_service.dart';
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

  group('Inventory DTO parsing', () {
    test('parses InventoryItemDto decimals and low-stock state', () {
      final item = InventoryItemDto.fromJson({
        'id': 1,
        'name': 'UltraTech PPC Cement (50kg)',
        'sku': 'CEM-UT-50',
        'category': 'Structural',
        'stock': 10.0,
        'unit': 'Bags',
        'minBuffer': 10.0,
        'location': 'Godown 1 - Navrangpura Site',
        'createdBy': 210002,
        'updatedAt': '2026-12-18T10:55:50.518045',
      });

      expect(item.id, 1);
      expect(item.stock, 10.0);
      expect(item.minBuffer, 10.0);
      expect(item.isLowStock, isTrue);
      expect(item.createdBy, 210002);
      expect(item.updatedAt, isNotNull);
    });

    test('parses DeductInventoryResponseDto and MaterialProjectUsageDto', () {
      final deduct = DeductInventoryResponseDto.fromJson({
        'item': {
          'id': 1,
          'name': 'Cement',
          'sku': 'CEM-1',
          'category': 'Structural',
          'stock': 75.5,
          'unit': 'Bags',
          'minBuffer': 10,
          'location': 'Godown 1',
          'createdBy': null,
          'updatedAt': null,
        },
        'log': {
          'id': 30001,
          'materialId': 1,
          'materialName': 'Cement',
          'quantity': 10.5,
          'unit': 'Bags',
          'projectId': 1,
          'projectName': 'Navrangpura Complex',
          'purpose': 'First floor column concreting',
          'loggedBy': 210002,
          'loggedByName': 'Rathod Pritesh',
          'createdAt': '2026-12-18T11:26:25.4758902',
        },
      });

      expect(deduct.item.stock, 75.5);
      expect(deduct.item.isLowStock, isFalse);
      expect(deduct.log.id, 30001);
      expect(deduct.log.quantity, 10.5);

      final usage = MaterialProjectUsageDto.fromJson({
        'projectId': 1,
        'projectName': 'Navrangpura Complex',
        'totalQuantity': 10.0,
        'unit': 'Bags',
      });
      expect(usage.projectId, 1);
      expect(usage.totalQuantity, 10.0);
    });
  });

  group('InventoryService HTTP requests & AppState integration', () {
    test('loads, creates, deducts, filters logs, and handles 409/400', () async {
      final List<String> seenRequests = [];

      final mockClient = MockClient((req) async {
        seenRequests.add('${req.method} ${req.url.path}${req.url.hasQuery ? '?${req.url.query}' : ''}');

        if (req.method == 'GET' && req.url.path == '/inventory') {
          expect(req.headers['Authorization'], 'Bearer test-jwt');
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'name': 'UltraTech PPC Cement (50kg)',
                'sku': 'CEM-UT-50',
                'category': 'Structural',
                'stock': 75.0,
                'unit': 'Bags',
                'minBuffer': 10.0,
                'location': 'Godown 1',
                'createdBy': 210002,
                'updatedAt': '2026-12-18T10:55:50.518045',
              }
            ]),
            200,
          );
        }

        if (req.method == 'POST' && req.url.path == '/inventory') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          if (body['sku'] == 'DUP-SKU') {
            return http.Response(
              jsonEncode({'message': 'Duplicate SKU'}),
              409,
            );
          }
          expect(body['sku'], 'STL-TMT-12');
          return http.Response(
            jsonEncode({
              'id': 2,
              'name': body['name'],
              'sku': body['sku'],
              'category': body['category'],
              'stock': body['stock'],
              'unit': body['unit'],
              'minBuffer': body['minBuffer'] ?? 10.0,
              'location': body['location'],
              'createdBy': 210002,
              'updatedAt': '2026-12-18T11:00:00',
            }),
            201,
          );
        }

        if (req.method == 'POST' && req.url.path == '/inventory/1/deduct') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          if ((body['quantity'] as num).toDouble() > 75.0) {
            return http.Response(
              jsonEncode({'message': 'Insufficient stock available.'}),
              400,
            );
          }
          return http.Response(
            jsonEncode({
              'item': {
                'id': 1,
                'name': 'UltraTech PPC Cement (50kg)',
                'sku': 'CEM-UT-50',
                'category': 'Structural',
                'stock': 65.0,
                'unit': 'Bags',
                'minBuffer': 10.0,
                'location': 'Godown 1',
                'createdBy': 210002,
                'updatedAt': '2026-12-18T11:26:25',
              },
              'log': {
                'id': 30001,
                'materialId': 1,
                'materialName': 'UltraTech PPC Cement (50kg)',
                'quantity': 10.0,
                'unit': 'Bags',
                'projectId': body['projectId'],
                'projectName': 'Navrangpura Complex',
                'purpose': body['purpose'],
                'loggedBy': 210002,
                'loggedByName': 'Rathod Pritesh',
                'createdAt': '2026-12-18T11:26:25.4758902',
              },
            }),
            200,
          );
        }

        if (req.method == 'GET' && req.url.path == '/inventory/logs') {
          return http.Response(
            jsonEncode([
              {
                'id': 30001,
                'materialId': 1,
                'materialName': 'UltraTech PPC Cement (50kg)',
                'quantity': 10.0,
                'unit': 'Bags',
                'projectId': 1,
                'projectName': 'Navrangpura Complex',
                'purpose': 'Column concreting',
                'loggedBy': 210002,
                'loggedByName': 'Rathod Pritesh',
                'createdAt': '2026-12-18T11:26:25',
              }
            ]),
            200,
          );
        }

        if (req.method == 'GET' && req.url.path == '/inventory/1/projects') {
          return http.Response(
            jsonEncode([
              {
                'projectId': 1,
                'projectName': 'Navrangpura Complex',
                'totalQuantity': 10.0,
                'unit': 'Bags',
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
      );

      await state.fetchInventory();
      expect(state.inventory.length, 1);
      expect(state.inventory.first.stock, 75.0);

      final created = await state.addInventoryItem(
        name: 'TMT Steel Bar',
        sku: 'stl-tmt-12',
        category: 'Structural',
        stock: 20,
        unit: 'Tons',
        minBuffer: 5,
        location: 'Yard B',
      );
      expect(created.id, 2);
      expect(state.inventory.length, 2);

      await expectLater(
        () => state.addInventoryItem(
          name: 'Dup',
          sku: 'dup-sku',
          category: 'Structural',
          stock: 10,
          unit: 'Bags',
          location: 'Yard B',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'SKU already exists. Please use a different SKU.',
          ),
        ),
      );

      final deducted = await state.deductInventoryItem(
        materialId: 1,
        quantity: 10,
        projectId: 1,
        purpose: 'First floor column concreting',
      );
      expect(deducted.item.stock, 65.0);
      expect(state.inventory.firstWhere((i) => i.id == 1).stock, 65.0);
      expect(state.inventoryLog.length, 1);

      await expectLater(
        () => state.deductInventoryItem(
          materialId: 1,
          quantity: 999,
          projectId: 1,
          purpose: 'Too much',
        ),
        throwsA(isA<ApiException>()),
      );

      await state.fetchInventoryLogs(projectId: 1, materialId: 99);
      expect(seenRequests.contains('GET /inventory/logs?projectId=1'), isTrue);

      await state.fetchInventoryLogs(materialId: 1);
      expect(seenRequests.contains('GET /inventory/logs?materialId=1'), isTrue);

      await state.fetchMaterialProjectUsage(1);
      expect(state.selectedMaterialProjectUsage.length, 1);
      expect(state.selectedMaterialProjectUsage.first.projectName,
          'Navrangpura Complex');

      await state.logout();
      expect(state.inventory, isEmpty);
      expect(state.inventoryLog, isEmpty);
      expect(state.selectedMaterialProjectUsage, isEmpty);
    });
  });

  group('Inventory UI widgets (Manager vs Admin)', () {
    testWidgets('ManagerShell Stock tab shows add/deduct, low-stock & logs',
        (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/projects') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'name': 'Navrangpura Complex',
                'location': 'Ahmedabad',
                'progress': 40,
                'status': 'In Progress',
                'deadline': 'Dec 2027',
              }
            ]),
            200,
          );
        }
        if (req.url.path == '/inventory') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'name': 'UltraTech PPC Cement (50kg)',
                'sku': 'CEM-UT-50',
                'category': 'Structural',
                'stock': 8.0,
                'unit': 'Bags',
                'minBuffer': 10.0,
                'location': 'Godown 1',
              }
            ]),
            200,
          );
        }
        if (req.url.path == '/inventory/logs') {
          return http.Response(jsonEncode([]), 200);
        }
        return http.Response('[]', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final state = AppState(
        tokenStorage: TokenStorage(),
        authServiceOverride: AuthService(apiClient),
        projectServiceOverride: ProjectService(apiClient),
        inventoryServiceOverride: InventoryService(apiClient),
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
          matching: find.text('Stock'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Stock'), findsOneWidget);
      expect(find.text('UltraTech PPC Cement (50kg)'), findsOneWidget);
      expect(find.text('Low Stock'), findsNWidgets(2));
      expect(find.text('Used in Projects'), findsOneWidget);
      expect(find.text('Log Usage'), findsOneWidget);
      expect(find.text('Usage History'), findsOneWidget);
    });

    testWidgets('AdminShell Stock tab is strictly read-only', (tester) async {
      final mockClient = MockClient((req) async {
        if (req.url.path == '/inventory') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'name': 'UltraTech PPC Cement (50kg)',
                'sku': 'CEM-UT-50',
                'category': 'Structural',
                'stock': 75.0,
                'unit': 'Bags',
                'minBuffer': 10.0,
                'location': 'Godown 1',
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
          matching: find.text('Stock'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('UltraTech PPC Cement (50kg)'), findsOneWidget);
      expect(find.text('Used in Projects'), findsOneWidget);
      expect(find.text('Usage History'), findsOneWidget);
      expect(find.text('Add Stock'), findsNothing);
      expect(find.text('Log Usage'), findsNothing);
    });
  });
}
