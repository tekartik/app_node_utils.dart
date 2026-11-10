# tekartik_app_node_utils

A tiny layer for Dart code compiled to JavaScript for Node.js (dart2js) that
also runs on the Dart VM: a `console` with an `out` and an `err` sink, the
environment variables (`platform.environment`) and the platform context
(`platformContext`). The build side (compile `bin/main.dart` with dart2js,
run it on node) is in the sibling packages `tekartik_app_node_build` and
`tekartik_app_node_build_menu` of the same repository.

## Getting started

Not on pub.dev, add it as a git dependency:

```yaml
dependencies:
  tekartik_app_node_utils:
    git:
      url: https://github.com/tekartik/app_node_utils.dart
      path: node_utils
```

```dart
import 'package:tekartik_app_node_utils/node_utils.dart';

void main() {
  var env = platform.environment;
  console.out.writeln('${env.length} environment variables');
  console.out.writeln('on node: ${platformContext.node != null}');
  console.err.writeln('errors go to stderr');
}
```

Run it on the VM with `dart run`, or on node: `dart test -p node` for a test,
or a dart2js build of `bin/main.dart` with `tekartik_app_node_build`
(`NodeAppBuilder().buildAndRun()`, see `tool/build_and_run_main.dart`).

## Platforms

| Runtime | `console` | `platform.environment` | `platformContext` |
|---|---|---|---|
| node (dart2js) | `process.stdout` / `process.stderr` (`writeln` through `console.log` / `console.error`) | `process.env` | `platformContextNode` (`node` set) |
| Dart VM | `stdout` / `stderr` | process_run `shellEnvironment` | `platformContextIo` (`io` set) |

A browser build picks the node implementation (`dart:js_interop` is there,
`process` is not): not supported.

## API

One import, `package:tekartik_app_node_utils/node_utils.dart`, three names:

* `console`: `console.out` and `console.err` are `StringSink`s and
  `Sink<List<int>>`s (`write`, `writeln`, `writeAll`, `writeCharCode`, `add`).
* `platform`: `platform.environment` (`Map<String, String>`).
* `platformContext`: a `PlatformContext` of
  [tekartik_platform](https://github.com/tekartik/platform.dart) (add that
  dependency to name its types).

## Common pitfalls

* Never print the whole `platform.environment`: it holds the secrets of the
  session (tokens, keys). Print what you need, or its length.
* On node, `writeln` goes through `console.log`/`console.error` while `write`
  writes to the process stream: mixing both on one line works, but end lines
  with `writeln`.
* `dart test -p node` needs `node` on the PATH; a test file shared with the VM
  is tagged `@TestOn('node || vm')` (see `dart_test.yaml`).
