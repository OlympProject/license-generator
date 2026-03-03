import 'dart:io';

import 'package:path/path.dart' as p;

class AppPathsService {
  AppPathsService({Directory? startDirectory})
      : _startDirectory = startDirectory ?? Directory.current.absolute;

  final Directory _startDirectory;

  late final Directory repoRoot = _resolveRepoRoot();
  late final Directory secretsDirectory =
      Directory(p.join(repoRoot.path, '.secrets'));
  late final Directory keysDirectory =
      Directory(p.join(secretsDirectory.path, 'keys'));
  late final File stateFile =
      File(p.join(secretsDirectory.path, 'license_admin_state.json'));

  Future<void> ensureInitialized() async {
    if (!secretsDirectory.existsSync()) {
      await secretsDirectory.create(recursive: true);
    }
    if (!keysDirectory.existsSync()) {
      await keysDirectory.create(recursive: true);
    }
  }

  Directory _resolveRepoRoot() {
    Directory current = _startDirectory;
    for (int i = 0; i < 6; i += 1) {
      if (Directory(p.join(current.path, 'packages', 'license_core'))
          .existsSync()) {
        return current;
      }
      if (current.parent.path == current.path) {
        break;
      }
      current = current.parent;
    }
    return _startDirectory;
  }
}

