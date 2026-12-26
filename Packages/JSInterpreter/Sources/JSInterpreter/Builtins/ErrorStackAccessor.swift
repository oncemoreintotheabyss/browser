import JSHeap

/// `Error.prototype.stack`, an accessor (the error-stack-accessor
/// proposal), giving the stack trace the error recorded when it was made
/// (`ErrorStackTrace.swift`).
///
/// Proposal: <https://github.com/tc39/proposal-error-stack-accessor>
extension JSRuntime {
  mutating func defineErrorStackAccessor(_ errorPrototype: JSObject, _ context: RealmContext) {
    let getter = makeBuiltin(
      "get stack", length: 0, realm: context.index, prototype: context.realm.functionPrototype,
      data: .undefined, Self.errorStackGetter)
    let setter = makeBuiltin(
      "set stack", length: 1, realm: context.index, prototype: context.realm.functionPrototype,
      data: .object(errorPrototype), Self.errorStackSetter)
    _ = try? heap.defineOwnProperty(
      errorPrototype, heap.propertyKey("stack"),
      PropertyDescriptor(
        getter: .object(getter), setter: .object(setter), enumerable: false, configurable: true))
  }

  /// get Error.prototype.stack: a TypeError for a primitive, undefined
  /// without [[ErrorData]], and otherwise the error's stack trace.
  static func errorStackGetter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard call.this.object != nil else {
      throw runtime.makeError(.typeError, "get Error.prototype.stack called on a primitive")
    }
    guard runtime.hasSlots(call.this, .errorData), let error = call.this.object else {
      return .undefined
    }
    return .string(runtime.heap.makeString(runtime.stackTraceText(of: error)))
  }

  /// set Error.prototype.stack: a TypeError for a primitive receiver or a
  /// value that is not a string, then SetterThatIgnoresPrototypeProperties
  /// with %Error.prototype% as the home.
  static func errorStackSetter(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    guard call.this.object != nil else {
      throw runtime.makeError(.typeError, "set Error.prototype.stack called on a primitive")
    }
    guard runtime.argument(call, 0).string != nil else {
      throw runtime.makeError(.typeError, "An error's stack must be a string")
    }
    let key = runtime.heap.propertyKey("stack")
    return try Self.ignoringPrototypeSetter(key)(&runtime, call)
  }
}
