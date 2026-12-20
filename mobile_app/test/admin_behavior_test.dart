import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_app/app.dart';
import 'package:library_app/core/network/api_client.dart';
import 'package:library_app/core/storage/local_storage.dart';
import 'package:library_app/core/theme/app_theme.dart';
import 'package:library_app/l10n/app_localizations.dart';
import 'package:library_app/providers/admin_books_provider.dart';
import 'package:library_app/providers/auth_provider.dart';
import 'package:library_app/providers/cart_provider.dart';
import 'package:library_app/providers/catalog_provider.dart';
import 'package:library_app/providers/favorites_provider.dart';
import 'package:library_app/providers/locale_provider.dart';
import 'package:library_app/providers/notifications_provider.dart';
import 'package:library_app/providers/orders_provider.dart';
import 'package:library_app/providers/reports_provider.dart';
import 'package:library_app/screens/auth/login_screen.dart';
import 'package:library_app/screens/manager/manage_books_screen.dart';
import 'package:library_app/screens/manager/manage_orders_screen.dart';
import 'package:library_app/screens/manager/manager_dashboard_screen.dart';
import 'package:library_app/screens/manager/reports_screen.dart';
import 'package:library_app/screens/orders/order_details_screen.dart';
import 'package:library_app/screens/profile/profile_screen.dart';
import 'package:library_app/services/auth_service.dart';
import 'package:library_app/services/books_service.dart';
import 'package:library_app/services/favorites_service.dart';
import 'package:library_app/services/notifications_service.dart';
import 'package:library_app/services/orders_service.dart';
import 'package:library_app/services/reports_service.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeApi extends ApiClient {
  _FakeApi(this.handler) : super(baseUrl: 'http://fake.test/api');

  final Future<dynamic> Function(
    String method,
    String path,
    Map<String, dynamic>? query,
    Object? body,
  ) handler;

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      handler('GET', path, query, null);

  @override
  Future<dynamic> post(String path, {Object? body}) =>
      handler('POST', path, null, body);

  @override
  Future<dynamic> put(String path, {Object? body}) =>
      handler('PUT', path, null, body);

  @override
  Future<dynamic> patch(String path, {Object? body}) =>
      handler('PATCH', path, null, body);

  @override
  Future<dynamic> delete(String path) => handler('DELETE', path, null, null);
}

class _Call {
  _Call(this.method, this.path, this.query, this.body);

  final String method;
  final String path;
  final Map<String, dynamic>? query;
  final Object? body;

  @override
  String toString() => '$method $path query=$query body=$body';
}

const _managerJson = {
  'id': 1,
  'full_name': 'Samer Manager',
  'phone': '0999999999',
  'role': 'manager',
};

const _typesJson = [
  {'id': 1, 'name': 'Novel', 'books_count': 2},
  {'id': 2, 'name': 'Science', 'books_count': 2},
];

const _booksJson = [
  {
    'id': 5,
    'title': 'Atomic Habits',
    'author': 'James Clear',
    'book_type_id': 2,
    'book_type': {'id': 2, 'name': 'Science'},
    'quantity': 6,
    'daily_price': 5,
    'description': 'A self development book.',
    'is_favorite': false,
  },
  {
    'id': 2,
    'title': 'Cosmos',
    'author': 'Carl Sagan',
    'book_type_id': 2,
    'book_type': {'id': 2, 'name': 'Science'},
    'quantity': 2,
    'daily_price': 3.75,
    'description': 'A journey through space and time.',
    'is_favorite': false,
  },
];

const _bookAtomic = {
  'id': 5,
  'title': 'Atomic Habits',
  'author': 'James Clear',
  'book_type_id': 2,
  'book_type': {'id': 2, 'name': 'Science'},
  'quantity': 6,
  'daily_price': 5,
  'description': 'A self development book.',
  'is_favorite': false,
};

const _orderPending = {
  'id': 9,
  'user_id': 11,
  'user': {'id': 11, 'full_name': 'Karam', 'phone': '0931850200', 'role': 'borrower'},
  'status': 'pending',
  'payment_status': 'unpaid',
  'payment_method': 'cash',
  'order_date': '2026-12-17',
  'total_amount': 112.5,
  'delivery_address': 'Jaramana',
  'delivery_phone': '0931850200',
  'items': [
    {
      'id': 11,
      'order_id': 9,
      'book_id': 5,
      'book': _bookAtomic,
      'quantity': 2,
      'borrow_date': '2026-12-17',
      'due_date': '2026-12-25',
      'actual_return_date': null,
      'daily_price': 5,
      'item_total': 90,
      'days_remaining': 7,
    },
  ],
  'items_count': 2,
};

const _orderApproved = {
  'id': 7,
  'user_id': 7,
  'user': {'id': 7, 'full_name': 'Lilian', 'phone': '0988888888', 'role': 'borrower'},
  'status': 'approved',
  'payment_status': 'unpaid',
  'payment_method': 'cash',
  'order_date': '2026-12-15',
  'total_amount': 84,
  'delivery_address': 'Jaramana',
  'delivery_phone': '0988888888',
  'items': [
    {
      'id': 7,
      'order_id': 7,
      'book_id': 5,
      'book': _bookAtomic,
      'quantity': 3,
      'borrow_date': '2026-12-15',
      'due_date': '2026-12-24',
      'actual_return_date': null,
      'daily_price': 5,
      'item_total': 84,
      'days_remaining': 6,
    },
  ],
  'items_count': 3,
};

const _orderRejected = {
  'id': 6,
  'user_id': 7,
  'user': {'id': 7, 'full_name': 'Lilian', 'phone': '0988888888', 'role': 'borrower'},
  'status': 'rejected',
  'payment_status': 'paid',
  'payment_method': 'cash',
  'order_date': '2026-12-10',
  'total_amount': 30,
  'delivery_address': 'Jaramana',
  'delivery_phone': '0988888888',
  'items': [
    {
      'id': 6,
      'order_id': 6,
      'book_id': 5,
      'book': _bookAtomic,
      'quantity': 1,
      'borrow_date': '2026-12-10',
      'due_date': '2026-12-20',
      'actual_return_date': null,
      'daily_price': 5,
      'item_total': 30,
      'days_remaining': 2,
    },
  ],
  'items_count': 1,
};

const _summaryJson = {
  'data': {
    'range': {'from': '2026-11-19', 'to': '2026-12-18'},
    'totals': {
      'orders': 24,
      'borrowed_books': 31,
      'active_loans': 4,
      'overdue_items': 2,
      'revenue': 56250.5,
      'unpaid_orders': 3,
    },
    'orders_by_status': {
      'pending': 1,
      'approved': 1,
      'active': 0,
      'completed': 0,
      'rejected': 1,
    },
    'books': {
      'titles': 4,
      'copies_available': 16,
      'low_stock': [
        {'id': 2, 'title': 'Cosmos', 'author': 'Carl Sagan', 'quantity': 2},
      ],
    },
    'top_books': [
      {'id': 5, 'title': 'Atomic Habits', 'author': 'James Clear', 'times_borrowed': 5},
    ],
    'series': [
      {'date': '2026-12-18', 'orders': 3, 'revenue': 175},
    ],
  },
};

const _notificationsJson = {
  'data': [
    {
      'id': 14,
      'message': 'New borrowing request #9 from Karam.',
      'type': 'order_created',
      'data': {
        'order_id': 9,
        'items_count': 2,
        'total_amount': 112.5,
        'customer_name': 'Karam',
      },
      'order_id': 9,
      'order_item_id': null,
      'read_at': null,
      'created_at': '2026-12-17T19:16:06+00:00',
    },
  ],
  'meta': {
    'current_page': 1,
    'last_page': 1,
    'per_page': 50,
    'total': 1,
    'unread_count': 4,
  },
};

class _FakeBackend {
  _FakeBackend({List<Map<String, dynamic>>? orders}) {
    final list = orders ?? [_orderPending, _orderApproved, _orderRejected];
    _orders = {
      for (final order in list) order['id'] as int: Map<String, dynamic>.from(order),
    };
  }

  late final Map<int, Map<String, dynamic>> _orders;
  final List<_Call> calls = [];

  Map<String, dynamic>? order(int id) => _orders[id];

  Future<dynamic> handle(
    String method,
    String path,
    Map<String, dynamic>? query,
    Object? body,
  ) async {
    calls.add(_Call(method, path, query, body));

    if (path == '/auth/login') {
      return {'token': 'fake-token', 'user': _managerJson};
    }
    if (path == '/auth/me') {
      return {'data': _managerJson};
    }
    if (path == '/auth/logout') {
      return {'message': 'ok'};
    }
    if (path == '/book-types') {
      return {'data': _typesJson};
    }
    if (path == '/books' && method == 'GET') {
      final search = (query?['search'] as String? ?? '').toLowerCase();
      final items = _booksJson
          .where(
            (book) =>
                search.isEmpty ||
                '${book['title']} ${book['author']}'.toLowerCase().contains(search),
          )
          .toList();
      return {
        'data': items,
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'per_page': 15,
          'total': items.length,
        },
      };
    }
    if (path == '/reports/summary') {
      return _summaryJson;
    }
    if (path == '/orders' && method == 'GET') {
      final items = _orders.values.toList();
      return {
        'data': items,
        'meta': {
          'current_page': 1,
          'last_page': 1,
          'per_page': 15,
          'total': items.length,
        },
      };
    }
    final orderMatch = RegExp(r'^/orders/(\d+)$').firstMatch(path);
    if (orderMatch != null && method == 'GET') {
      final current = _orders[int.parse(orderMatch.group(1)!)];
      return {'data': current ?? <String, dynamic>{}};
    }
    final statusMatch = RegExp(r'^/orders/(\d+)/status$').firstMatch(path);
    if (statusMatch != null && method == 'PATCH') {
      final id = int.parse(statusMatch.group(1)!);
      final payload = Map<String, dynamic>.from(body! as Map);
      final updated = {..._orders[id]!, 'status': payload['status']};
      _orders[id] = updated;
      return {'data': updated};
    }
    final paymentMatch = RegExp(r'^/orders/(\d+)/payment$').firstMatch(path);
    if (paymentMatch != null && method == 'PATCH') {
      final id = int.parse(paymentMatch.group(1)!);
      final payload = Map<String, dynamic>.from(body! as Map);
      final updated = {..._orders[id]!, 'payment_status': payload['payment_status']};
      _orders[id] = updated;
      return {'data': updated};
    }
    if (path == '/notifications') {
      return _notificationsJson;
    }
    return <String, dynamic>{'data': <dynamic>[]};
  }
}

Future<void> _pumpFrames(WidgetTester tester, {int frames = 12, int ms = 120}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(Duration(milliseconds: ms));
  }
}

Future<void> _setView(
  WidgetTester tester, {
  required double width,
  required double height,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _Harness {
  _Harness({required this.providers, required this.locale, required this.storage});

  final List<SingleChildWidget> providers;
  final LocaleProvider locale;
  final LocalStorage storage;
}

Future<_Harness> _buildHarness(_FakeBackend backend, {bool login = true}) async {
  SharedPreferences.setMockInitialValues({'app_locale': 'en'});
  final storage = await LocalStorage.create();
  final api = _FakeApi(backend.handle);
  final authService = AuthService(api);
  final booksService = BooksService(api);
  final ordersService = OrdersService(api);
  final favoritesService = FavoritesService(api);
  final notificationsService = NotificationsService(api);
  final reportsService = ReportsService(api);
  final auth = AuthProvider(apiClient: api, storage: storage, authService: authService);
  final locale = LocaleProvider(storage);

  if (login) {
    final ok = await auth.login(phone: '0999999999', password: '123456');
    if (!ok) throw StateError('fake login failed');
  }

  return _Harness(
    storage: storage,
    locale: locale,
    providers: [
      Provider<ApiClient>.value(value: api),
      Provider<BooksService>.value(value: booksService),
      Provider<OrdersService>.value(value: ordersService),
      Provider<FavoritesService>.value(value: favoritesService),
      Provider<ReportsService>.value(value: reportsService),
      ChangeNotifierProvider<LocaleProvider>.value(value: locale),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider(create: (_) => CatalogProvider(booksService)),
      ChangeNotifierProvider(create: (_) => FavoritesProvider(favoritesService)),
      ChangeNotifierProvider(create: (_) => CartProvider()),
      ChangeNotifierProvider(create: (_) => OrdersProvider(ordersService)),
      ChangeNotifierProvider(create: (_) => NotificationsProvider(notificationsService)),
      ChangeNotifierProvider(create: (_) => ReportsProvider(reportsService)),
      ChangeNotifierProvider(create: (_) => AdminBooksProvider(booksService)),
    ],
  );
}

Widget _wrap(_Harness harness, Widget home) {
  return MultiProvider(
    providers: harness.providers,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      locale: harness.locale.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  );
}

Future<LocalStorage> _pumpFullApp(
  WidgetTester tester,
  _FakeBackend backend, {
  required double width,
  required double height,
}) async {
  await _setView(tester, width: width, height: height);
  SharedPreferences.setMockInitialValues({'app_locale': 'en'});
  final storage = await LocalStorage.create();
  await storage.saveToken('fake-token');
  await storage.saveUser(_managerJson);
  await tester.pumpWidget(
    LibraryApp(storage: storage, apiClient: _FakeApi(backend.handle)),
  );
  await _pumpFrames(tester, frames: 15, ms: 200);
  return storage;
}

void main() {
  testWidgets('wide sidebar sign out asks for confirmation and clears providers', (tester) async {
    final backend = _FakeBackend();
    final storage = await _pumpFullApp(tester, backend, width: 1400, height: 900);

    expect(find.byType(ManagerDashboardScreen), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Sign out'), findsOneWidget);

    // Unread notifications badge is wired to the dashboard bell.
    final badge = find.byType(Badge);
    expect(badge, findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('4')), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to sign out?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to sign out?'), findsNothing);
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);
    expect(backend.calls.where((call) => call.path == '/auth/logout'), isEmpty);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await _pumpFrames(tester, frames: 15, ms: 150);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(backend.calls.any((call) => call.method == 'POST' && call.path == '/auth/logout'), isTrue);
    expect(storage.token, isNull);

    final context = tester.element(find.byType(LoginScreen));
    expect(context.read<AuthProvider>().isAuthenticated, isFalse);
    expect(context.read<OrdersProvider>().orders, isEmpty);
    expect(context.read<NotificationsProvider>().unreadCount, 0);
    expect(context.read<CatalogProvider>().types, isEmpty);
    expect(context.read<AdminBooksProvider>().books, isEmpty);
  });

  testWidgets('narrow bottom navigation reaches every manager section', (tester) async {
    final backend = _FakeBackend();
    await _pumpFullApp(tester, backend, width: 390, height: 844);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);

    await tester.tap(find.text('Books'));
    await _pumpFrames(tester);
    expect(find.byType(ManageBooksScreen), findsOneWidget);

    await tester.tap(find.text('Orders'));
    await _pumpFrames(tester);
    expect(find.byType(ManageOrdersScreen), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await _pumpFrames(tester);
    expect(find.byType(ReportsScreen), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await _pumpFrames(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await _pumpFrames(tester);
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);
  });

  testWidgets('wide sidebar reaches the same manager sections', (tester) async {
    final backend = _FakeBackend();
    await _pumpFullApp(tester, backend, width: 1400, height: 900);

    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);

    await tester.tap(find.text('Books'));
    await _pumpFrames(tester);
    expect(find.byType(ManageBooksScreen), findsOneWidget);

    await tester.tap(find.text('Orders'));
    await _pumpFrames(tester);
    expect(find.byType(ManageOrdersScreen), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await _pumpFrames(tester);
    expect(find.byType(ReportsScreen), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await _pumpFrames(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await _pumpFrames(tester);
    expect(find.byType(ManagerDashboardScreen), findsOneWidget);
  });

  testWidgets('approved order can be rejected from the list only after confirmation', (tester) async {
    final backend = _FakeBackend();
    final harness = await _buildHarness(backend);
    await _setView(tester, width: 390, height: 1400);
    await tester.pumpWidget(_wrap(harness, const ManageOrdersScreen()));
    await _pumpFrames(tester);

    // Rejected orders expose no action menu, so only pending and approved show one.
    expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(2));

    final approvedCard = find.ancestor(of: find.text('Order #7'), matching: find.byType(Card));
    Finder approvedMenu() =>
        find.descendant(of: approvedCard, matching: find.byIcon(Icons.more_vert_rounded));

    await tester.tap(approvedMenu());
    await tester.pumpAndSettle();
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('Returned'), findsOneWidget);
    expect(find.text('Reject order'), findsOneWidget);
    expect(find.text('Mark as paid'), findsOneWidget);

    await tester.tap(find.text('Reject order'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to change the status of this order?'), findsOneWidget);
    expect(backend.calls.where((call) => call.path.endsWith('/status')), isEmpty);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(backend.calls.where((call) => call.path.endsWith('/status')), isEmpty);

    await tester.tap(approvedMenu());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reject order'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await _pumpFrames(tester);

    final statusCall = backend.calls.singleWhere((call) => call.path == '/orders/7/status');
    expect(statusCall.method, 'PATCH');
    expect(statusCall.body, {'status': 'rejected'});
    expect(backend.order(7)!['status'], 'rejected');
    await _pumpFrames(tester, frames: 20, ms: 300);
    expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(1));
    expect(find.text('Order status updated'), findsNothing);
  });

  testWidgets('order details supports payment toggle and rejecting an approved order', (tester) async {
    final backend = _FakeBackend();
    final harness = await _buildHarness(backend);
    await _setView(tester, width: 390, height: 844);
    await tester.pumpWidget(_wrap(harness, const OrderDetailsScreen(orderId: 7)));
    await _pumpFrames(tester);

    expect(find.text('Shipped'), findsWidgets);
    expect(find.widgetWithText(OutlinedButton, 'Reject order'), findsOneWidget);

    await tester.tap(find.text('Mark as paid'));
    await _pumpFrames(tester);
    final paymentCall = backend.calls.singleWhere((call) => call.path == '/orders/7/payment');
    expect(paymentCall.method, 'PATCH');
    expect(paymentCall.body, {'payment_status': 'paid'});
    expect(find.text('Mark as unpaid'), findsOneWidget);
    await _pumpFrames(tester, frames: 20, ms: 300);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Reject order'));
    await tester.pumpAndSettle();
    expect(find.text('Are you sure you want to change the status of this order?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await _pumpFrames(tester);

    final statusCall = backend.calls.singleWhere((call) => call.path == '/orders/7/status');
    expect(statusCall.method, 'PATCH');
    expect(statusCall.body, {'status': 'rejected'});
    expect(find.text('Reject order'), findsNothing);
    expect(find.text('Mark as unpaid'), findsNothing);
    expect(find.text('Rejected'), findsWidgets);
    await _pumpFrames(tester, frames: 20, ms: 300);
  });

  testWidgets('manage books search clear button shows immediately and resets the query', (tester) async {
    final backend = _FakeBackend();
    final harness = await _buildHarness(backend);
    await _setView(tester, width: 390, height: 844);
    await tester.pumpWidget(_wrap(harness, const ManageBooksScreen()));
    await _pumpFrames(tester);

    expect(find.byIcon(Icons.close_rounded), findsNothing);

    await tester.enterText(find.byType(TextField), 'Atomic');
    await tester.pump();
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 450));
    await _pumpFrames(tester);
    expect(
      backend.calls.any(
        (call) => call.path == '/books' && call.query?['search'] == 'Atomic',
      ),
      isTrue,
    );

    await tester.tap(find.byIcon(Icons.close_rounded));
    await _pumpFrames(tester);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
    expect(
      backend.calls.any(
        (call) => call.path == '/books' && (call.query?['search'] as String? ?? '').isEmpty,
      ),
      isTrue,
    );
    expect(find.text('Atomic Habits'), findsWidgets);
  });
}
