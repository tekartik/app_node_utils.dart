// The fake firebase cli is a sh script.
@TestOn('vm && !windows')
library;

import 'dart:io';

import 'package:path/path.dart';
import 'package:process_run/shell.dart';
import 'package:tekartik_app_node_build/gcf_build.dart';
import 'package:test/test.dart';

/// A fake `firebase` logging its calls as `<cwd>|<args>` in `$FAKE_LOG`:
/// nothing is served nor deployed.
const _fakeFirebase = r'''#!/bin/sh
echo "$(pwd -P)|firebase $*" >> "$FAKE_LOG"
exit 0
''';

void main() {
  test('GcfNodeAppBuilder.buildAndServe builds the srcFile', () async {
    var top = await Directory.systemTemp.createTemp('gcf_builder_serve_');
    try {
      var bin = Directory(join(top.path, 'fake_bin'))..createSync();
      var firebase = File(join(bin.path, 'firebase'));
      await firebase.writeAsString(_fakeFirebase);
      await runExecutableArguments('chmod', ['+x', firebase.path]);
      var log = File(join(top.path, 'fake.log'));
      var env = ShellEnvironment()
        ..paths.prepend(bin.path)
        ..vars['FAKE_LOG'] = log.path;
      // Never the real firebase cli.
      expect(await which('firebase', environment: env), firebase.path);
      shellEnvironment = env;
      addTearDown(() => shellEnvironment = null);

      // The functions package: an entry point other than bin/main.dart.
      var package = join(top.path, 'my_functions');
      await Directory(join(package, 'bin')).create(recursive: true);
      await File(
        join(package, 'bin', 'other.dart'),
      ).writeAsString("void main() {\n  print('other_marker');\n}\n");

      var builder = GcfNodeAppBuilder(
        options: GcfNodeAppOptions(
          projectId: 'demo-app-node-build-test',
          packageTop: package,
          srcFile: 'other.dart',
        ),
      );
      await builder.buildAndServe();

      expect(
        File(
          join(package, 'deploy', 'functions', 'index.js'),
        ).readAsStringSync(),
        contains('other_marker'),
      );
      var deployPath = Directory(
        join(package, 'deploy'),
      ).resolveSymbolicLinksSync();
      expect(log.readAsLinesSync(), [
        '$deployPath|firebase serve --project demo-app-node-build-test',
      ]);
    } finally {
      await top.delete(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
