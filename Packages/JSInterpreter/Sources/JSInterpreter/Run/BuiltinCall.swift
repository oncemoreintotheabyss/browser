import JSHeap

/// A running call of a built-in function: the realm it runs in, and how
/// many frames were below it. The built-in is the running execution context
/// until a call from it pushes another frame.
///
/// ECMA-262 section 10.3.1: <https://tc39.es/ecma262/#sec-built-in-function-objects-call-thisargument-argumentslist>
struct BuiltinCall {
  var frameCount: Int
  var realm: UInt32
  /// The function called, for stack traces; undefined for the engine's own
  /// steps that run as a built-in, which show in no trace.
  var callee: JSValue = .undefined
}
