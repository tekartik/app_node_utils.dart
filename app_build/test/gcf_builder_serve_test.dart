// The fake firebase and npm clis are sh scripts.
@TestOn('vm && !windows')
library;

import 'dart:convert';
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

/// A fake `npm` logging its calls as [_fakeFirebase] does, its install
/// writing the installed `firebase-functions` 7.2.5 module.
const _fakeNpm = r'''#!/bin/sh
echo "$(pwd -P)|npm $*" >> "$FAKE_LOG"
mkdir -p node_modules/firebase-functions
echo '{"name":"firebase-functions","version":"7.2.5"}' > node_modules/firebase-functions/package.json
exit 0
''';

/// Puts the fake `firebase` and `npm` first on the PATH of the process shell
/// environment (until the end of the test), returns the log of their calls.
Future<File> _fakeClis(String top) async {
  var bin = Directory(join(top, 'fake_bin'))..createSync();
  var env = ShellEnvironment()..vars['FAKE_LOG'] = join(top, 'fake.log');
  env.paths.prepend(bin.path);
  for (var entry in {'firebase': _fakeFirebase, 'npm': _fakeNpm}.entries) {
    var file = File(join(bin.path, entry.key));
    await file.writeAsString(entry.value);
    await runExecutableArguments('chmod', ['+x', file.path]);
    // Never the real cli.
    expect(await which(entry.key, environment: env), file.path);
  }
  shellEnvironment = env;
  addTearDown(() => shellEnvironment = null);
  return File(env.vars['FAKE_LOG']!);
}

void main() {
  test('GcfNodeAppBuilder.buildAndServe builds the srcFile', () async {
    var top = await Directory.systemTemp.createTemp('gcf_builder_serve_');
    try {
      var log = await _fakeClis(top.path);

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

  test('GcfNodeAppBuilder.deployFunctions npmInstall', () async {
    var top = await Directory.systemTemp.createTemp('gcf_builder_deploy_');
    try {
      var log = await _fakeClis(top.path);

      // A deploy folder without its node_modules (a fresh clone).
      var package = join(top.path, 'my_functions');
      var functions = Directory(join(package, 'deploy', 'functions'))
        ..createSync(recursive: true);
      await File(join(functions.path, 'package.json')).writeAsString(
        jsonEncode({
          'dependencies': {'firebase-functions': '^7.2.5'},
        }),
      );
      var builder = GcfNodeAppBuilder(
        options: GcfNodeAppOptions(
          projectId: 'demo-app-node-build-test',
          packageTop: package,
          functions: ['api'],
        ),
      );
      // Not asked: no npm install.
      await builder.deployFunctions();
      // Missing: installed before the deploy.
      await builder.deployFunctions(npmInstall: true);
      // Up to date: not installed again.
      await builder.deployFunctions(npmInstall: true);

      var deployPath = Directory(
        join(package, 'deploy'),
      ).resolveSymbolicLinksSync();
      var deploy =
          '$deployPath|firebase --project demo-app-node-build-test'
          ' deploy --only functions:api';
      expect(log.readAsLinesSync(), [
        deploy,
        '${functions.resolveSymbolicLinksSync()}|npm install',
        deploy,
        deploy,
      ]);
    } finally {
      await top.delete(recursive: true);
    }
  });
}
