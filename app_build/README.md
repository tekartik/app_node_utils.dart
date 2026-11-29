# tekartik_app_node_build

Build tools for Dart code compiled to Node.js, for `tool/` scripts:

- compile a `bin/` entry point with dart2js (the node preamble added), copy it
  to a deploy folder and run it with `node`;
- build, emulate and deploy Firebase (Google Cloud) Functions written in Dart
  (`deploy/functions/index.js` and the `firebase` cli), or Aliyun Function
  Compute (`fun` cli);
- check the npm dependencies of the deployed package and `npm install` only
  when needed;
- run the CI of a node package (`nodePackageRunCi`).

They start `dart`, `node`, `npm` and `firebase` processes (process_run
`Shell`): Dart VM only (Linux, macOS, Windows), never in the node code itself.
The raw node compilation is in
[tekartik_build_node](https://github.com/tekartik/build_node.dart).

## Getting started

A git dependency (not on pub.dev):

```yaml
dev_dependencies:
  tekartik_app_node_build:
    git:
      url: https://github.com/tekartik/app_node_utils.dart
      path: app_build
```

`node` and `npm` must be on the PATH (and the `firebase` cli for functions).

A node app, `bin/main.dart` compiled to `deploy/main.js` then run:

```dart
// tool/run.dart
import 'package:tekartik_app_node_build/app_build.dart';

Future<void> main() async {
  // bin/main.dart, deploy/ by default, see NodeAppOptions.
  var builder = NodeAppBuilder();
  await builder.compileAndRun(); // dart compile js, then node deploy/main.js
}
```

Firebase functions written in Dart, `bin/main.dart` compiled to
`deploy/functions/index.js`, `deploy/` being a firebase folder (`firebase
init` run in it):

```dart
// tool/functions.dart
import 'package:tekartik_app_node_build/gcf_build.dart';

Future<void> main(List<String> args) async {
  var builder = GcfNodeAppBuilder(
    options: GcfNodeAppOptions(projectId: 'my-project-dev'),
  );
  if (args.contains('deploy')) {
    await builder.buildAndDeployFunctions(); // firebase deploy --only functions
  } else {
    // firebase emulators:start --only functions
    await builder.buildAndServeFunctions();
  }
}
```

More setup (the `build.yaml` of the legacy build_runner build, `deploy/`
`.gitignore`, node test configuration): [doc/setup.md](doc/setup.md),
[doc/setup_gcf.md](doc/setup_gcf.md),
[doc/setup_node_only.md](doc/setup_node_only.md).

## Libraries

| Import | Holds |
| --- | --- |
| `package:tekartik_app_node_build/app_build.dart` | `NodeAppBuilder` / `NodeAppOptions`, `nodePackageCompileJs`, `nodePackageCopyToDeploy`, `nodePackageRun`, `nodePackageClean`, `nodePackageRunCi`, the npm check |
| `package:tekartik_app_node_build/gcf_build.dart` | `GcfNodeAppBuilder` / `GcfNodeAppOptions`, `gcfNodePackage*` build, serve, deploy and npm functions |
| `package:tekartik_app_node_build/npm_build.dart` | the npm check alone, npm version ranges (`npmVersionConstraintParse`...) |
| `package:tekartik_app_node_build/afc_build.dart` | Aliyun Function Compute build and deploy |
| `package:tekartik_app_node_build/package.dart` | `nodePackageRunCi` (for `tool/run_ci.dart`) |

## npm dependencies check

`package:tekartik_app_node_build/npm_build.dart` checks the `package.json`
of a node package against minimum constraints and the installed
`node_modules`, running `npm install` only when needed:

```dart
import 'package:tekartik_app_node_build/npm_build.dart';

Future<void> main() async {
  var result = await nodePackageNpmInstallIfNeeded(
    'deploy/functions',
    minConstraints: {'firebase-admin': '^14.4.0'},
    // bump package.json if below the minimum
    updatePackageJson: true,
  );
  print(result.isOk);
}
```

`nodePackageNpmCheck` does the same check without installing anything,
`gcfNodePackageNpmInstallIfNeeded` / `GcfNodeAppBuilder.npmInstallIfNeeded`
target the generated `deploy/functions` package.

## Pitfalls

* `GcfNodeAppOptions.port` is the port of `firebase serve` (`serve()`); the
  functions emulator (`serveFunctions()`) listens on the
  `emulators.functions.port` of `firebase.json` (5001 by default), the
  `firebase emulators:start` command has no port option.
* `srcFile` names a file of `srcDir` (`main.dart`, `main_v1.dart`), not a
  sub folder path.
* `clean()` deletes `build/` and `<deployDir>/index.js` (the gcf builder:
  `<deployDir>/functions/index.js`), nothing else of the deploy folder.
* `deployFunctions(force: true)` adds `--force`: the functions no longer in
  the deploy folder are deleted without confirmation.
* The `node_modules` of `deploy/functions` is git ignored: from a fresh clone
  the deploy fails ("Couldn't find firebase-functions package") until
  `npm install` runs there. `deployFunctions(npmInstall: true)` (and
  `buildAndDeployFunctions`) runs `npmInstallIfNeeded()` first.
* Without options, `GcfNodeAppBuilder` uses the `TEKARTIK_FIREBASE_PROJECT_ID`
  environment variable (`getDefaultProjectId()`), `-unset-project-id-` when it
  is not set.
* `compile()` / `compileAndRun()` call `dart compile js` directly. The older
  `build()` / `buildAndRun()` / `nodeBuild()` go through `build_runner` and
  need the `build.yaml` of [doc/setup.md](doc/setup.md).
