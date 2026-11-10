@TestOn('vm')
library;

import 'package:tekartik_app_node_build/src/gcf_common.dart';
import 'package:test/test.dart';

void main() {
  group('gcf', () {
    group('option', () {
      test('no param', () {
        GcfNodeAppOptions();
      });
    });
    test('gcfNodePackageServeFunctionsCommand', () {
      expect(
        gcfNodePackageServeFunctionsCommand(),
        'firebase emulators:start --only functions',
      );
      expect(
        gcfNodePackageServeFunctionsCommand(projectId: 'my_prj'),
        'firebase --project my_prj emulators:start --only functions',
      );
      expect(
        gcfNodePackageServeFunctionsCommand(
          projectId: 'my_prj',
          functions: ['function1', 'function2'],
        ),
        'firebase --project my_prj emulators:start --only functions:function1,functions:function2',
      );
      // `firebase emulators:start` has no port option (`firebase.json`
      // `emulators.functions.port` sets it): `-p` would fail the command.
      expect(
        gcfNodePackageServeFunctionsCommand(port: 5001),
        'firebase emulators:start --only functions',
      );
    });
    test('gcfNodePackageDeployFunctionsCommand', () {
      expect(
        gcfNodePackageDeployFunctionsCommand(),
        'firebase deploy --only functions',
      );
      expect(
        gcfNodePackageDeployFunctionsCommand(projectId: 'my_prj'),
        'firebase --project my_prj deploy --only functions',
      );
      expect(
        gcfNodePackageDeployFunctionsCommand(
          functions: ['function1', 'function2'],
        ),
        'firebase deploy --only functions:function1,functions:function2',
      );
      expect(
        gcfNodePackageDeployFunctionsCommand(force: true),
        'firebase deploy --only functions --force',
      );
      expect(
        gcfNodePackageDeployFunctionsCommand(force: false),
        'firebase deploy --only functions',
      );
      expect(
        gcfNodePackageDeployFunctionsCommand(
          projectId: 'my_prj',
          functions: ['function1'],
          force: true,
        ),
        'firebase --project my_prj deploy --only functions:function1 --force',
      );
    });
  });
}
