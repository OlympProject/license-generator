import 'dart:io';

import 'package:file_selector/file_selector.dart';

class ExportService {
  Future<String?> exportText({
    required String suggestedName,
    required String contents,
  }) async {
    final FileSaveLocation? location = await getSaveLocation(
      suggestedName: suggestedName,
    );
    if (location == null) {
      return null;
    }

    final File file = File(location.path);
    await file.writeAsString(contents);
    return file.path;
  }
}

