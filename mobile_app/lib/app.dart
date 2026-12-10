import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/admin_books_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/notifications_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/reports_provider.dart';
import 'services/auth_service.dart';
import 'services/books_service.dart';
import 'services/favorites_service.dart';
import 'services/notifications_service.dart';
import 'services/orders_service.dart';
import 'services/reports_service.dart';

class LibraryApp extends StatefulWidget {
  const LibraryApp({super.key, required this.storage, required this.apiClient});

  final LocalStorage storage;
  final ApiClient apiClient;

  @override
  State<LibraryApp> createState() => _LibraryAppState();
}

class _LibraryAppState extends State<LibraryApp> {
  late final BooksService _booksService;
  late final AuthService _authService;
  late final OrdersService _ordersService;
  late final FavoritesService _favoritesService;
  late final NotificationsService _notificationsService;
  late final ReportsService _reportsService;

  @override
  void initState() {
    super.initState();
    _booksService = BooksService(widget.apiClient);
    _authService = AuthService(widget.apiClient);
    _ordersService = OrdersService(widget.apiClient);
    _favoritesService = FavoritesService(widget.apiClient);
    _notificationsService = NotificationsService(widget.apiClient);
    _reportsService = ReportsService(widget.apiClient);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: widget.apiClient),
        Provider<BooksService>.value(value: _booksService),
        Provider<OrdersService>.value(value: _ordersService),
        Provider<FavoritesService>.value(value: _favoritesService),
        Provider<ReportsService>.value(value: _reportsService),
        ChangeNotifierProvider(create: (_) => LocaleProvider(widget.storage)),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            apiClient: widget.apiClient,
            storage: widget.storage,
            authService: _authService,
          ),
        ),
        ChangeNotifierProvider(create: (_) => CatalogProvider(_booksService)),
        ChangeNotifierProvider(create: (_) => FavoritesProvider(_favoritesService)),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => OrdersProvider(_ordersService)),
        ChangeNotifierProvider(create: (_) => NotificationsProvider(_notificationsService)),
        ChangeNotifierProvider(create: (_) => ReportsProvider(_reportsService)),
        ChangeNotifierProvider(create: (_) => AdminBooksProvider(_booksService)),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createRouter(context.read<AuthProvider>());
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.tr('appName'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.light,
      locale: locale.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}
