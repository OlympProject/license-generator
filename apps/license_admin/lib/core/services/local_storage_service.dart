import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/app_state_snapshot.dart';
import '../models/key_record.dart';
import 'app_paths_service.dart';

class LocalStorageService {
  LocalStorageService({AppPathsService? pathsService})
      : pathsService = pathsService ?? AppPathsService();

  final AppPathsService pathsService;

  Future<void> initialize() => pathsService.ensureInitialized();

  Future<List<KeyRecord>> loadKeys() async {
    await initialize();
    final List<KeyRecord> records = <KeyRecord>[];
    for (final FileSystemEntity entity
        in pathsService.keysDirectory.listSync().toList(growable: false)) {
      if (entity is! File || p.extension(entity.path) != '.json') {
        continue;
      }

      final Map<String, Object?> json = Map<String, Object?>.from(
        jsonDecode(await entity.readAsString()) as Map<String, Object?>,
      );
      records.add(KeyRecord.fromJson(json));
    }

    records.sort((KeyRecord a, KeyRecord b) => a.kid.compareTo(b.kid));
    return records;
  }

  Future<void> saveKey(KeyRecord record) async {
    await initialize();
    final File file =
        File(p.join(pathsService.keysDirectory.path, '${record.kid}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(record.toJson()),
    );
  }

  Future<AppStateSnapshot> loadAppState() async {
    await initialize();
    if (!pathsService.stateFile.existsSync()) {
      return AppStateSnapshot.empty();
    }

    final Map<String, Object?> json = Map<String, Object?>.from(
      jsonDecode(await pathsService.stateFile.readAsString())
          as Map<String, Object?>,
    );
    return AppStateSnapshot.fromJson(json);
  }

  Future<void> saveAppState(AppStateSnapshot snapshot) async {
    await initialize();
    await pathsService.stateFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(snapshot.toJson()),
    );
  }
}

