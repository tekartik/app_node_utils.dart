import 'console_none.dart'
    if (dart.library.js_interop) 'console_node.dart'
    if (dart.library.io) 'console_io.dart'
    as impl;

/// The standard output and error sinks.
abstract class Console {
  /// Standard output (`process.stdout` on node, `stdout` on the VM).
  ConsoleSink get out;

  /// Standard error (`process.stderr` on node, `stderr` on the VM).
  ConsoleSink get err;
}

/// A text and bytes sink; on node `writeln` goes through `console.log` /
/// `console.error`, the other methods write to the process stream.
abstract class ConsoleSink extends Object
    implements Sink<List<int>>, StringSink {}

/// The console of the current platform (node or the Dart VM).
Console get console => impl.console;
