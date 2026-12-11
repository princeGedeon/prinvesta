import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/app_preferences.dart';

class AppPreferencesService {
  Future<File> _file() async {
    final root = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'Prinvesta'),
    );
    await root.create(recursive: true);
    return File(p.join(root.path, 'app_preferences.json'));
  }

  Future<AppPreferences> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const AppPreferences();
      return AppPreferences.fromJson(
        Map<String, dynamic>.from(jsonDecode(await file.readAsString()) as Map),
      );
    } catch (_) {
      return const AppPreferences();
    }
  }

  Future<void> save(AppPreferences preferences) async {
    try {
      final file = await _file();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(
        jsonEncode(preferences.toJson()),
        flush: true,
      );
      await temporary.rename(file.path);
    } catch (_) {}
  }
}
