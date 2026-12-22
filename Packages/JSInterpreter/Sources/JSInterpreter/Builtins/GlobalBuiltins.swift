import JSHeap

/// The global object's own properties that are not installed elsewhere:
/// the value properties and the host's `print`.
extension JSRuntime {
  mutating func installGlobalBuiltins(_ context: inout RealmContext) {
    let realm = context.realm
    let global = realm.globalObject
    defineBuiltinProperty(global, heap.propertyKey("globalThis"), .object(global))
    defineConstant(global, "NaN", .number(.nan))
    defineConstant(global, "Infinity", .number(.infinity))
    defineConstant(global, "undefined", .undefined)
    let eval = defineMethod(global, "eval", 1, context, Self.indirectEval)
    context.realm.intrinsics[.eval] = eval
    defineMethod(global, "print", 1, context, Self.print)
  }

  /// `print(...values)`: the host's way out, one line per call.
  static func print(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    var pieces: [String] = []
    for value in runtime.arguments(call) {
      pieces.append(runtime.heap.repairedSwiftString(of: try runtime.toString(value)))
    }
    runtime.output(pieces.joined(separator: " "))
    return .undefined
  }
}
