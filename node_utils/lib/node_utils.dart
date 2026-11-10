/// Node.js (dart2js) and Dart VM utilities: [console] (an `out` and an `err`
/// sink), [platform] (`platform.environment`) and [platformContext].
///
/// On node: `process.stdout`/`process.stderr`, `process.env` and
/// `platformContextNode`; on the VM: `stdout`/`stderr`, process_run
/// `shellEnvironment` and `platformContextIo`.
library;

export 'src/console/console.dart' show console;
export 'src/node.dart' show platformContext, platform;
