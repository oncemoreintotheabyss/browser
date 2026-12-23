import JSHeap

/// Wrapped function exotic objects: a function of one realm as another
/// realm sees it, passing only primitives and wrapped functions across.
///
/// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-wrapped-function-exotic-objects>
extension JSRuntime {
  /// GetWrappedValue: a primitive as it is, a callable wrapped for
  /// `realm`, and a TypeError for any other object.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-getwrappedvalue>
  mutating func wrappedValue(_ value: JSValue, in realm: Int) throws(JSThrow) -> JSValue {
    guard let object = value.object else { return value }
    guard heap.isCallable(value) else {
      throw makeError(.typeError, "Only primitives and functions can cross a ShadowRealm")
    }
    return .object(try wrappedFunction(object, in: realm))
  }

  /// WrappedFunctionCreate: a function of `realm` that calls `target`,
  /// with its name and length copied.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-wrappedfunctioncreate>
  private mutating func wrappedFunction(_ target: JSObject, in realm: Int) throws(JSThrow)
    -> JSObject
  {
    let slots = HostFunctionSlots(
      function: closureNumber(.shadowRealmWrappedCall), realm: UInt32(realm),
      isConstructor: false, data: .object(target))
    let wrapped = heap.makeHostFunction(slots, prototype: realms[realm].functionPrototype)
    _ = heap.root(.object(wrapped))
    do {
      try copyNameAndLength(to: wrapped, from: target)
    } catch {
      if isInterrupted { throw error }
      throw makeError(.typeError, "The wrapped function's name or length cannot be read")
    }
    return wrapped
  }

  /// CopyNameAndLength with no prefix and no bound arguments: the
  /// target's own length, made a nonnegative integer or infinity, and its
  /// name if it is a string.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-copynameandlength>
  private mutating func copyNameAndLength(to function: JSObject, from target: JSObject)
    throws(JSThrow)
  {
    var length = 0.0
    if try hasOwnProperty(target, keys.length) {
      let targetLength = try get(target, keys.length, receiver: .object(target))
      if let number = targetLength.number {
        length = number.isNaN ? 0 : max(number.rounded(.towardZero), 0)
      }
    }
    let name = try get(target, keys.name, receiver: .object(target))
    let nameValue = name.string != nil ? name : .string(heap.makeString(""))
    _ = try? heap.defineOwnProperty(
      function, keys.length,
      .data(.number(length + 0), writable: false, enumerable: false, configurable: true))
    _ = try? heap.defineOwnProperty(
      function, keys.name,
      .data(nameValue, writable: false, enumerable: false, configurable: true))
  }

  /// A wrapped function's [[Call]] ( thisArgument, argumentsList ): the
  /// arguments and this wrapped for the target's realm, and the result
  /// for the wrapped function's; anything the target throws becomes a
  /// TypeError.
  ///
  /// ShadowRealm proposal: <https://tc39.es/proposal-shadowrealm/#sec-wrapped-function-exotic-objects-call-thisargument-argumentslist>
  static func shadowRealmWrappedCall(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    guard let target = call.data.object else { return .undefined }
    let callerRealm = runtime.currentRealmIndex
    let result: JSValue
    do {
      let targetRealm = try runtime.functionRealm(of: target)
      var arguments: [JSValue] = []
      for argument in runtime.arguments(call) {
        arguments.append(try runtime.wrappedValue(argument, in: targetRealm))
      }
      let this = try runtime.wrappedValue(call.this, in: targetRealm)
      result = try runtime.callFunction(.object(target), this: this, arguments: arguments)
    } catch {
      if runtime.isInterrupted { throw error }
      throw runtime.makeError(.typeError, "A function across a ShadowRealm threw")
    }
    return try runtime.wrappedValue(result, in: callerRealm)
  }
}
