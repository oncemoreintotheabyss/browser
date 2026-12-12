import JSHeap
import JSNumerics

/// SharedArrayBuffer objects (ECMA-262 section 25.2), growable ones
/// included. There is one agent, so a shared block is an ordinary one that
/// is never detached and never shrinks.
extension JSRuntime {
  mutating func installSharedArrayBufferBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.sharedArrayBufferPrototype] = prototype
    let constructor = defineConstructor(
      "SharedArrayBuffer", 1, prototype: prototype, context, Self.sharedArrayBufferConstructor)
    context.realm.intrinsics[.sharedArrayBufferConstructor] = constructor
    defineGetter(
      constructor, key: .symbol(symbols.species), name: "[Symbol.species]", context,
      Self.returnThis)
    defineGetter(
      prototype, key: heap.propertyKey("byteLength"), name: "byteLength", context,
      Self.sharedArrayBufferByteLength)
    defineMethod(prototype, "grow", 1, context, Self.sharedArrayBufferGrow)
    defineGetter(
      prototype, key: heap.propertyKey("growable"), name: "growable", context,
      Self.sharedArrayBufferGrowable)
    defineGetter(
      prototype, key: heap.propertyKey("maxByteLength"), name: "maxByteLength", context,
      Self.sharedArrayBufferMaxByteLength)
    defineMethod(prototype, "slice", 2, context, Self.sharedArrayBufferSlice)
    defineToStringTag(prototype, "SharedArrayBuffer")
  }

  /// SharedArrayBuffer ( length [ , options ] ).
  ///
  /// ECMA-262 section 25.2.3.1: <https://tc39.es/ecma262/#sec-sharedarraybuffer-length>
  static func sharedArrayBufferConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor SharedArrayBuffer requires 'new'")
    }
    let byteLength = try runtime.toIndex(runtime.argument(call, 0), "array buffer length")
    let maxByteLength = try runtime.maxByteLengthOption(runtime.argument(call, 1))
    return .object(
      try runtime.allocateArrayBuffer(
        call.newTarget, byteLength: byteLength, maxByteLength: maxByteLength, shared: true))
  }

  /// get SharedArrayBuffer.prototype.byteLength.
  ///
  /// ECMA-262 section 25.2.5.1: <https://tc39.es/ecma262/#sec-get-sharedarraybuffer.prototype.bytelength>
  static func sharedArrayBufferByteLength(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(
      call, "SharedArrayBuffer.prototype.byteLength", shared: true)
    return .number(Double(runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0))
  }

  /// SharedArrayBuffer.prototype.grow ( newLength ): new bytes are zero,
  /// and a shared buffer never shrinks.
  ///
  /// ECMA-262 section 25.2.5.3: <https://tc39.es/ecma262/#sec-sharedarraybuffer.prototype.grow>
  static func sharedArrayBufferGrow(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "SharedArrayBuffer.prototype.grow"
    let buffer = try runtime.thisArrayBuffer(call, method, shared: true)
    guard let maxByteLength = runtime.heap.arrayBufferData(of: buffer)?.maxByteLength else {
      throw runtime.makeError(.typeError, "\(method) called on a fixed-length SharedArrayBuffer")
    }
    let newByteLength = try runtime.toIndex(runtime.argument(call, 0), "length")
    let currentByteLength = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    if newByteLength > maxByteLength {
      throw runtime.makeError(.rangeError, "\(method): length exceeds maxByteLength")
    }
    if newByteLength < currentByteLength {
      throw runtime.makeError(.rangeError, "\(method): a SharedArrayBuffer cannot shrink")
    }
    runtime.heap.withArrayBufferData(of: buffer) { data in
      data.bytes?.append(contentsOf: repeatElement(0, count: newByteLength - currentByteLength))
    }
    return .undefined
  }

  /// get SharedArrayBuffer.prototype.growable.
  ///
  /// ECMA-262 section 25.2.5.4: <https://tc39.es/ecma262/#sec-get-sharedarraybuffer.prototype.growable>
  static func sharedArrayBufferGrowable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(
      call, "SharedArrayBuffer.prototype.growable", shared: true)
    return .boolean(runtime.heap.arrayBufferData(of: buffer)?.isFixedLength == false)
  }

  /// get SharedArrayBuffer.prototype.maxByteLength: the byte length of a
  /// fixed-length buffer.
  ///
  /// ECMA-262 section 25.2.5.5: <https://tc39.es/ecma262/#sec-get-sharedarraybuffer.prototype.maxbytelength>
  static func sharedArrayBufferMaxByteLength(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(
      call, "SharedArrayBuffer.prototype.maxByteLength", shared: true)
    let data = runtime.heap.arrayBufferData(of: buffer)
    return .number(Double(data?.maxByteLength ?? data?.byteLength ?? 0))
  }

  /// SharedArrayBuffer.prototype.slice ( start, end ).
  ///
  /// ECMA-262 section 25.2.5.6: <https://tc39.es/ecma262/#sec-sharedarraybuffer.prototype.slice>
  static func sharedArrayBufferSlice(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let method = "SharedArrayBuffer.prototype.slice"
    let buffer = try runtime.thisArrayBuffer(call, method, shared: true)
    let length = runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0
    let first = toClampedIndex(try runtime.toNumber(runtime.argument(call, 0)), length: length)
    let end = runtime.argument(call, 1)
    let final = end.isUndefined ? length : toClampedIndex(try runtime.toNumber(end), length: length)
    let newLength = max(final - first, 0)
    let constructor = try runtime.speciesConstructor(
      buffer, default: runtime.currentRealm[.sharedArrayBufferConstructor])
    let made = try runtime.constructFunction(constructor, arguments: [.number(Double(newLength))])
    guard let target = made.object, let data = runtime.heap.arrayBufferData(of: target),
      data.isShared
    else {
      throw runtime.makeError(
        .typeError, "\(method): the species did not make a SharedArrayBuffer")
    }
    if target == buffer { throw runtime.makeError(.typeError, "\(method): the same buffer") }
    if data.byteLength < newLength {
      throw runtime.makeError(.typeError, "\(method): the species made too short a buffer")
    }
    runtime.copyBytes(from: buffer, at: first, to: target, at: 0, count: newLength)
    return made
  }
}
