import JSHeap

/// DataView objects (ECMA-262 section 25.3). A DataView keeps
/// [[ViewedArrayBuffer]], [[ByteOffset]], and [[ByteLength]] (undefined for
/// `auto`) in its internal slots; its reads and writes are the typed
/// arrays' byte conversions, in either byte order.
extension JSRuntime {
  mutating func installDataViewBuiltins(_ context: inout RealmContext) {
    let prototype = heap.makeObject(prototype: context.realm.objectPrototype)
    _ = heap.makePersistentRoot(.object(prototype))
    context.realm.intrinsics[.dataViewPrototype] = prototype
    defineConstructor("DataView", 1, prototype: prototype, context, Self.dataViewConstructor)
    defineGetter(
      prototype, key: heap.propertyKey("buffer"), name: "buffer", context, Self.dataViewBuffer)
    defineGetter(
      prototype, key: heap.propertyKey("byteLength"), name: "byteLength", context,
      Self.dataViewByteLength)
    defineGetter(
      prototype, key: heap.propertyKey("byteOffset"), name: "byteOffset", context,
      Self.dataViewByteOffset)
    for type in TypedArrayElementType.allCases where type != .uint8Clamped {
      let name = Self.dataViewTypeName(type)
      defineMethod(prototype, "get\(name)", 1, context, Self.dataViewGet(type))
      defineMethod(prototype, "set\(name)", 2, context, Self.dataViewSet(type))
    }
    defineToStringTag(prototype, "DataView")
  }

  /// The type's name in DataView's method names: `Int8`, `Float64`.
  static func dataViewTypeName(_ type: TypedArrayElementType) -> String {
    String(typedArrayName(type).dropLast("Array".count))
  }

  /// DataView ( buffer [ , byteOffset [ , byteLength ] ] ).
  ///
  /// ECMA-262 section 25.3.2.1: <https://tc39.es/ecma262/#sec-dataview-buffer-byteoffset-bytelength>
  static func dataViewConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    if call.newTarget.isUndefined {
      throw runtime.makeError(.typeError, "Constructor DataView requires 'new'")
    }
    guard let buffer = runtime.argument(call, 0).object,
      runtime.heap.arrayBufferData(of: buffer) != nil
    else {
      throw runtime.makeError(.typeError, "DataView: the first argument must be an ArrayBuffer")
    }
    let offset = try runtime.toIndex(runtime.argument(call, 1), "DataView offset")
    let lengthArgument = runtime.argument(call, 2)
    var byteLength = try runtime.dataViewRange(buffer, offset: offset, length: nil)
    if !lengthArgument.isUndefined {
      byteLength = try runtime.toIndex(lengthArgument, "DataView length")
      _ = try runtime.dataViewRange(buffer, offset: offset, length: byteLength)
    }
    let prototype = try runtime.prototype(from: call.newTarget) { $0[.dataViewPrototype] }
    _ = try runtime.dataViewRange(
      buffer, offset: offset, length: lengthArgument.isUndefined ? nil : byteLength)
    let length = byteLength.map { JSValue.number(Double($0)) } ?? .undefined
    let view = runtime.makeObject(
      prototype: prototype, slots: .dataView,
      values: [.object(buffer), .number(Double(offset)), length])
    return .object(view)
  }

  /// The checks DataView's constructor makes of the buffer, before and
  /// after it looks up the prototype: a TypeError once detached, a
  /// RangeError when the view would not fit. Returns the view's byte
  /// length when no length was given: the rest of a fixed-length buffer,
  /// nil (`auto`) for a resizable one.
  private mutating func dataViewRange(_ buffer: JSObject, offset: Int, length: Int?)
    throws(JSThrow) -> Int?
  {
    guard let data = heap.arrayBufferData(of: buffer), !data.isDetached else {
      throw makeError(.typeError, "DataView: the ArrayBuffer is detached")
    }
    if offset > data.byteLength { throw makeError(.rangeError, "DataView: offset is too large") }
    if let length {
      if offset + length > data.byteLength {
        throw makeError(.rangeError, "DataView: length is too large")
      }
      return length
    }
    return data.isFixedLength ? data.byteLength - offset : nil
  }

  /// The slots of the DataView a method was called on, or a TypeError.
  mutating func thisDataView(_ call: HostCall, _ method: String) throws(JSThrow)
    -> DataViewSlots
  {
    guard let object = call.this.object, let slots = heap.internalSlots(of: object),
      slots.kind == InternalSlotKind.dataView.rawValue, let buffer = slots.values[0].object
    else {
      throw makeError(.typeError, "\(method) called on a value that is not a DataView")
    }
    return DataViewSlots(
      buffer: buffer, offset: Int(slots.values[1].number ?? 0),
      length: slots.values[2].number.map { Int($0) })
  }

  /// GetViewByteLength, or a TypeError when IsViewOutOfBounds.
  ///
  /// ECMA-262 section 25.3.1.3: <https://tc39.es/ecma262/#sec-getviewbytelength>
  mutating func viewByteLength(_ view: DataViewSlots, _ method: String) throws(JSThrow) -> Int {
    guard let data = heap.arrayBufferData(of: view.buffer), !data.isDetached,
      view.offset <= data.byteLength, view.offset + (view.length ?? 0) <= data.byteLength
    else {
      throw makeError(.typeError, "\(method): the DataView is detached or out of bounds")
    }
    return view.length ?? data.byteLength - view.offset
  }

  /// get DataView.prototype.buffer.
  ///
  /// ECMA-262 section 25.3.4.1: <https://tc39.es/ecma262/#sec-get-dataview.prototype.buffer>
  static func dataViewBuffer(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    .object(try runtime.thisDataView(call, "get DataView.prototype.buffer").buffer)
  }

  /// get DataView.prototype.byteLength: 0 when out of bounds.
  ///
  /// ECMA-262 section 25.3.4.2: <https://tc39.es/ecma262/#sec-get-dataview.prototype.bytelength>
  static func dataViewByteLength(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "get DataView.prototype.byteLength"
    let view = try runtime.thisDataView(call, method)
    let byteLength = try? runtime.viewByteLength(view, method)
    return .number(Double(byteLength ?? 0))
  }

  /// get DataView.prototype.byteOffset: 0 when out of bounds.
  ///
  /// ECMA-262 section 25.3.4.3: <https://tc39.es/ecma262/#sec-get-dataview.prototype.byteoffset>
  static func dataViewByteOffset(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let method = "get DataView.prototype.byteOffset"
    let view = try runtime.thisDataView(call, method)
    let byteLength = try? runtime.viewByteLength(view, method)
    return .number(byteLength == nil ? 0 : Double(view.offset))
  }

  /// DataView.prototype.getInt8 and the rest: GetViewValue.
  ///
  /// ECMA-262 section 25.3.1.5: <https://tc39.es/ecma262/#sec-getviewvalue>
  static func dataViewGet(_ type: TypedArrayElementType) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let method = "DataView.prototype.get\(dataViewTypeName(type))"
      let view = try runtime.thisDataView(call, method)
      let index = try runtime.toIndex(runtime.argument(call, 0), "DataView index")
      let littleEndian = runtime.toBoolean(runtime.argument(call, 1))
      let start = try runtime.viewPosition(view, index: index, type, method)
      let bytes = runtime.heap.arrayBufferData(of: view.buffer)?.bytes ?? []
      let bits = type.loadBits(from: bytes, at: start, littleEndian: littleEndian)
      return runtime.heap.typedArrayValue(ofBits: bits, type)
    }
  }

  /// DataView.prototype.setInt8 and the rest: SetViewValue.
  ///
  /// ECMA-262 section 25.3.1.6: <https://tc39.es/ecma262/#sec-setviewvalue>
  static func dataViewSet(_ type: TypedArrayElementType) -> HostFunction {
    { runtime, call throws(JSThrow) in
      let method = "DataView.prototype.set\(dataViewTypeName(type))"
      let view = try runtime.thisDataView(call, method)
      try runtime.requireMutable(buffer: view.buffer, method)
      let index = try runtime.toIndex(runtime.argument(call, 0), "DataView index")
      let value = try runtime.toElementValue(runtime.argument(call, 1), type)
      let littleEndian = runtime.toBoolean(runtime.argument(call, 2))
      let start = try runtime.viewPosition(view, index: index, type, method)
      let bits = runtime.heap.typedArrayBits(of: value, type) ?? 0
      runtime.heap.withArrayBufferData(of: view.buffer) { data in
        guard data.bytes != nil else { return }
        type.storeBits(bits, into: &data.bytes!, at: start, littleEndian: littleEndian)
      }
      return .undefined
    }
  }

  /// Where in the buffer a get or set reads: a TypeError when the view is
  /// out of bounds, a RangeError when the element does not fit in it.
  private mutating func viewPosition(
    _ view: DataViewSlots,
    index: Int,
    _ type: TypedArrayElementType,
    _ method: String
  ) throws(JSThrow) -> Int {
    let viewSize = try viewByteLength(view, method)
    if index + type.size > viewSize {
      throw makeError(.rangeError, "\(method): offset is outside the bounds of the DataView")
    }
    return index + view.offset
  }
}
