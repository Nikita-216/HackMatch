import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'providers/hackmatch_store.dart';
import 'services/database_helper.dart';
import 'services/hackmatch_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = HackMatchRepository(DatabaseHelper.instance);
  final store = HackMatchStore(repository);
  await store.initialize();
  runApp(HackMatchApp(store: store));
}
