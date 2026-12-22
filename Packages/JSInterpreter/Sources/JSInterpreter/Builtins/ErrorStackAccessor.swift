import JSHeap

/// `Error.prototype.stack`, an accessor (the error-stack-accessor
/// proposal). The runtime records no stack traces yet (#2268), so an
/// error's stack is the empty string.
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
    guard runtime.hasSlots(call.this, .errorData) else { return .undefined }
    return .string(runtime.heap.makeString(""))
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
