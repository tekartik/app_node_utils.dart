# tekartik_app_node_build_menu

Console menus (`dev_build` menus) around the
[tekartik_app_node_build](../app_build/README.md) builders: one
`tool/build_menu.dart` script gives build, run, emulate and deploy items for a
Dart app compiled to Node.js, Google Cloud (Firebase) Functions included, and
an `nbm` command with the pub items of any package.

Dart VM tooling (`tool/`, `bin/`), Linux, macOS and Windows: it starts `dart`,
`node`, `npm` and `firebase` processes, never in the node code itself.

## Getting started

A git dependency (not on pub.dev), in the `dev_dependencies` of the node app
package:

```yaml
dev_dependencies:
  tekartik_app_node_build_menu:
    git:
      url: https://github.com/tekartik/app_node_utils.dart
      path: app_build_menu
  # The node_build build and build & run items build with build_runner
  build_runner:
  build_web_compilers:
```

`node` and `npm` must be on the PATH, and the `firebase` cli for the functions
items.

```dart
// tool/build_menu.dart, run with `dart run tool/build_menu.dart`
import 'package:tekartik_app_node_build_menu/app_build_menu.dart';

void main(List<String> args) {
  mainMenuConsole(args, () {
    // build, run, clean, build & run of bin/main.dart (deploy/)
    nodeMenuAppContent(options: NodeAppOptions());
    // pub get, pub upgrade, run_ci... of the current package
    menuAppContent();
  });
}
```

The menu is interactive; the arguments of the script pick items by their
index (`dart run tool/build_menu.dart 0 1`), `--help` tells more.

## What to use

| Function | Declares |
| --- | --- |
| `nodeMenuAppContent(options:)` | a `node_build` menu: `build`, `run`, `clean`, `build & run` of a `NodeAppBuilder` |
| `gcfMenuAppContent(builders:)` | one `target ...` menu per `GcfNodeAppBuilder` (`options:` alone for a single one, inline) |
| `gcfMenuAppBuilderContent(builder:)` | the items of one functions builder: `npm`, then `gcf_build` (build, serve, serveFunctions, deploy...) |
| `menuAppContent(path:)` | a `pub` menu: list sub projects, `run_ci`, `run_ci (node)`, `pub_get`, `pub_upgrade` |

The single import re-exports `package:dev_build/menu/menu_io.dart` (`menu`,
`item`, `enter`, `write`...) and the whole `tekartik_app_node_build` api
(`app_build.dart`, `gcf_build.dart`, `afc_build.dart`).

Functions targets (dev and prod):

```dart
import 'package:tekartik_app_node_build_menu/app_build_menu.dart';

var devBuilder = GcfNodeAppBuilder(
  target: 'dev',
  options: GcfNodeAppOptions(projectId: 'my-project-dev', srcFile: 'main.dart'),
);
var prodBuilder = GcfNodeAppBuilder(
  target: 'prod',
  options: devBuilder.options.copyWith(projectId: 'my-project'),
);

void main(List<String> args) {
  mainMenuConsole(args, () {
    gcfMenuAppContent(builders: [devBuilder, prodBuilder]);
    menuAppContent();
  });
}
```

## The nbm command

`nbm [<package path> [menu arguments]]` opens the `pub` menu of a package (the
current directory by default). Activate it from the `app_build_menu` folder of
a checkout of this repository:

```shell
dart pub global activate -s path .
nbm
```

## Pitfalls

- The `node_build` `build` and `build & run` items use the legacy
  build_runner build (a `build.yaml`, `build_runner` and `build_web_compilers`
  dev dependencies) and always deploy `bin/main.dart` as `deploy/index.js`,
  whatever `NodeAppOptions.srcFile` says (the copy fails without a
  `bin/main.dart`); only `run` uses `srcFile` (`deploy/<srcFile>.js`). For
  another entry point call `NodeAppBuilder(options:).compileAndRun()` from a
  script.
- `serveFunctions` starts the functions emulator on the real project of
  `projectId`: a function it runs reaches, in production, the services that
  are not emulated. Its port is the `emulators.functions.port` of
  `firebase.json`, `GcfNodeAppOptions.port` is the one of `serve`.
- `gcfMenuAppContent()` with neither `builders:` nor `options:` uses the
  `TEKARTIK_FIREBASE_PROJECT_ID` environment variable as the project id, else
  `-unset-project-id-`; options without `projectId` let the `firebase` cli use
  the default project of the `.firebaserc` of the deploy folder.
- The menu declaration callback is synchronous: only `item` and `enter`
  bodies may be `async`.

The agent skill of this package: `skills/tekartik-app-node-build-menu-setup`.
