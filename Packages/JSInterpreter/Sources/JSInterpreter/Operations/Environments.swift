import JSBytecode
import JSHeap

/// Bindings in environments, and the temporal dead zone.
extension JSRuntime {
  @inline(__always)
  func slotValue(_ environment: JSValue, hops: UInt16, slot: UInt16) -> JSValue {
    guard var current = environment.object else { return .undefined }
    for _ in 0..<hops {
      guard let parent = heap.parent(ofEnvironment: current) else { return .undefined }
      current = parent
    }
    return heap.environmentSlot(Int(slot), of: current)
  }

  @inline(__always)
  mutating func setSlotValue(_ environment: JSValue, hops: UInt16, slot: UInt16, _ value: JSValue) {
    guard var current = environment.object else { return }
    for _ in 0..<hops {
      guard let parent = heap.parent(ofEnvironment: current) else { return }
      current = parent
    }
    heap.setEnvironmentSlot(Int(slot), of: current, to: value)
  }

  /// A binding read or written before its declaration ran: GetBindingValue
  /// and SetMutableBinding on an uninitialized binding throw a
  /// ReferenceError.
  @inline(__always)
  mutating func checkInitialized(_ register: Register, _ name: NameIndex, _ state: ExecutionState)
    throws(JSThrow)
  {
    if value(register, state).isEmpty {
      throw makeError(
        .referenceError, "Cannot access '\(nameText(name, state))' before initialization")
    }
  }
}

/// Making error objects for the engine's own throws.
extension JSRuntime {
  /// A new error of `kind` from the running code's realm, as a throw.
  public mutating func makeError(_ kind: ErrorKind, _ message: String) -> JSThrow {
    JSThrow(.object(makeErrorObject(kind, message, realm: currentRealm)))
  }

  mutating func makeErrorObject(_ kind: ErrorKind, _ message: String, realm: Realm) -> JSObject {
    let error = heap.makeObject(prototype: realm.errorPrototypes[kind])
    heap.setInternalSlots(
      InternalSlots(
        kind: InternalSlotKind.errorData.rawValue, values: stackTraceSlots(isPending: true)),
      of: error)
    _ = try? heap.defineOwnProperty(
      error, keys.message,
      .data(
        .string(heap.makeString(message)), writable: true, enumerable: false, configurable: true))
    return error
  }

  /// The language error for an internal method's abrupt completion.
  mutating func objectOperationError(_ error: ObjectOperationError) -> JSThrow {
    switch error {
    case .invalidArrayLength: makeError(.rangeError, "Invalid array length")
    case .symbolToNumber: makeError(.typeError, "Cannot convert a Symbol value to a number")
    case .bigIntToNumber: makeError(.typeError, "Cannot convert a BigInt value to a number")
    case .needsPrimitive: makeError(.typeError, "Cannot convert object to primitive value")
    case .needsNumber: makeError(.typeError, "Cannot convert object to a number")
    }
  }

  /// A short description of a value for an error message, which calls no
  /// user code.
  func describeForError(_ value: JSValue) -> String {
    if let string = value.string { return "\"\(heap.repairedSwiftString(of: string))\"" }
    if let number = value.number { return "\(number)" }
    if value.isUndefined { return "undefined" }
    if value.isNull { return "null" }
    if let boolean = value.boolean { return "\(boolean)" }
    if value.isSymbol { return "Symbol()" }
    return heap.isCallable(value) ? "function" : "object"
  }
}
