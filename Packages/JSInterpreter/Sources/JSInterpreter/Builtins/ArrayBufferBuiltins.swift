import JSHeap

/// ArrayBuffer objects (ECMA-262 section 25.1): the constructor, its
/// statics, and the prototype's accessors. The methods that make or change
/// buffers are in `ArrayBufferMethods.swift`.
extension JSRuntime {
  mutating func installArrayBufferBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.arrayBufferPrototype] = prototype
    let constructor = defineConstructor(
      "ArrayBuffer", 1, prototype: prototype, context, Self.arrayBufferConstructor)
    context.realm.intrinsics[.arrayBufferConstructor] = constructor
    defineMethod(constructor, "isView", 1, context, Self.arrayBufferIsView)
    defineGetter(
      constructor, key: .symbol(symbols.species), name: "[Symbol.species]", context,
      Self.returnThis)
    defineGetter(
      prototype, key: heap.propertyKey("byteLength"), name: "byteLength", context,
      Self.arrayBufferByteLength)
    defineGetter(
      prototype, key: heap.propertyKey("detached"), name: "detached", context,
      Self.arrayBufferDetached)
    defineGetter(
      prototype, key: heap.propertyKey("maxByteLength"), name: "maxByteLength", context,
      Self.arrayBufferMaxByteLength)
    defineGetter(
      prototype, key: heap.propertyKey("resizable"), name: "resizable", context,
      Self.arrayBufferResizable)
    defineMethod(prototype, "resize", 1, context, Self.arrayBufferResize)
    defineMethod(prototype, "slice", 2, context, Self.arrayBufferSlice)
    defineMethod(prototype, "transfer", 0, context, Self.arrayBufferTransfer)
    defineMethod(prototype, "transferToFixedLength", 0, context, Self.arrayBufferTransferToFixed)
    installImmutableArrayBufferBuiltins(prototype, &context)
    defineToStringTag(prototype, "ArrayBuffer")
  }

  /// ArrayBuffer ( length [ , options ] ).
  ///
  /// ECMA-262 section 25.1.4.1: <https://tc39.es/ecma262/#sec-arraybuffer-length>
  static func arrayBufferConstructor(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor ArrayBuffer requires 'new'")
    }
    let byteLength = try runtime.toIndex(runtime.argument(call, 0), "array buffer length")
    let maxByteLength = try runtime.maxByteLengthOption(runtime.argument(call, 1))
    return .object(
      try runtime.allocateArrayBuffer(
        call.newTarget, byteLength: byteLength, maxByteLength: maxByteLength))
  }

  /// ArrayBuffer.isView ( arg ): whether it has [[ViewedArrayBuffer]].
  ///
  /// ECMA-262 section 25.1.5.1: <https://tc39.es/ecma262/#sec-arraybuffer.isview>
  static func arrayBufferIsView(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .boolean(runtime.viewedBuffer(of: runtime.argument(call, 0)) != nil)
  }

  /// The [[ViewedArrayBuffer]] of a typed array or a DataView.
  func viewedBuffer(of value: JSValue) -> JSObject? {
    guard let object = value.object else { return nil }
    if let slots = heap.internalSlots(of: object), slots.kind == InternalSlotKind.dataView.rawValue
    {
      return slots.values[0].object
    }
    return heap.typedArrayView(of: object)?.buffer
  }

  /// get ArrayBuffer.prototype.byteLength: 0 once detached.
  ///
  /// ECMA-262 section 25.1.6.2: <https://tc39.es/ecma262/#sec-get-arraybuffer.prototype.bytelength>
  static func arrayBufferByteLength(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(call, "ArrayBuffer.prototype.byteLength")
    return .number(Double(runtime.heap.arrayBufferData(of: buffer)?.byteLength ?? 0))
  }

  /// get ArrayBuffer.prototype.detached.
  ///
  /// ECMA-262 section 25.1.6.3: <https://tc39.es/ecma262/#sec-get-arraybuffer.prototype.detached>
  static func arrayBufferDetached(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(call, "ArrayBuffer.prototype.detached")
    return .boolean(runtime.heap.arrayBufferData(of: buffer)?.isDetached ?? false)
  }

  /// get ArrayBuffer.prototype.maxByteLength: the byte length of a
  /// fixed-length buffer, 0 once detached.
  ///
  /// ECMA-262 section 25.1.6.4: <https://tc39.es/ecma262/#sec-get-arraybuffer.prototype.maxbytelength>
  static func arrayBufferMaxByteLength(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(call, "ArrayBuffer.prototype.maxByteLength")
    guard let data = runtime.heap.arrayBufferData(of: buffer), !data.isDetached else {
      return .number(0)
    }
    return .number(Double(data.maxByteLength ?? data.byteLength))
  }

  /// get ArrayBuffer.prototype.resizable.
  ///
  /// ECMA-262 section 25.1.6.5: <https://tc39.es/ecma262/#sec-get-arraybuffer.prototype.resizable>
  static func arrayBufferResizable(_ runtime: inout JSRuntime, _ call: HostCall)
    throws(JSThrow) -> JSValue
  {
    let buffer = try runtime.thisArrayBuffer(call, "ArrayBuffer.prototype.resizable")
    return .boolean(runtime.heap.arrayBufferData(of: buffer)?.isFixedLength == false)
  }
}
