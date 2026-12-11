import 'package:flutter/material.dart';

import 'core/storage/local_storage.dart';
import 'core/network/api_client.dart';
import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = await LocalStorage.create();
  final apiClient = ApiClient();

  runApp(LibraryApp(storage: storage, apiClient: apiClient));
}
