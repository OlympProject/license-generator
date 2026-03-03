import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:license_admin/core/models/license_draft.dart';
import 'package:license_admin/core/services/app_paths_service.dart';
import 'package:license_admin/core/services/local_storage_service.dart';
import 'package:license_admin/core/state/app_controller.dart';

void main() {
  group('AppController', () {
    late Directory tempRoot;
    late AppController controller;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('license_admin_test');
      await Directory('${tempRoot.path}/packages/license_core')
          .create(recursive: true);
      controller = AppController(
        storageService: LocalStorageService(
          pathsService: AppPathsService(startDirectory: tempRoot),
        ),
      );
      await controller.initialize();
    });

    tearDown(() async {
      controller.dispose();
      if (tempRoot.existsSync()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('generateKeyPair stores an active key', () async {
      await controller.generateKeyPair();

      expect(controller.keys, hasLength(1));
      expect(controller.activeKey, isNotNull);
    });

    test('generateLicense creates unlimited lifetime payload', () async {
      await controller.generateKeyPair();
      await controller.generateLicense(
        const LicenseDraft(
          iss: 'olympcustomer',
          customer: 'Example GmbH',
          instanceId: '11111111-2222-4333-8444-555555555555',
          modules: <String>['inventory'],
          maxUsers: 0,
          lifetime: true,
          exp: null,
          supportLifetime: true,
          supportExp: null,
          branding: false,
          updatesChannel: 'stable',
        ),
      );

      expect(controller.lastGeneratedLicense, isNotNull);
      expect(controller.lastGeneratedLicense!.payload.maxUsers, 0);
      expect(controller.lastGeneratedLicense!.payload.exp, isNull);
    });
  });
}
