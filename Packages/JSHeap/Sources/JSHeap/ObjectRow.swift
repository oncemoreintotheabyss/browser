/// Which internal methods an object has. Exotic kinds override some of the
/// ordinary ones; proxies, functions, and the rest join this list as they are
/// built.
enum ObjectKind: UInt8 {
  case ordinary
  /// An Array exotic object (10.4.2): its own [[DefineOwnProperty]] and a
  /// `length` kept in its element store.
  case array
  /// An ECMAScript function object (10.2): ordinary internal methods plus
  /// [[Call]], and [[Construct]] if its slots say so.
  case function
  /// A bound function exotic object (10.4.1).
  case boundFunction
  /// A built-in function implemented by the embedder (10.3).
  case hostFunction
  /// A TypedArray exotic object (10.4.5): its numeric keys are its
  /// elements, in the buffer its `TypedArrayView` names.
  case typedArray
  /// A mapped arguments exotic object (10.4.4): indices in its
  /// `ParameterMap` read and write environment slots.
  case mappedArguments
  /// Not a language object: an environment the interpreter keeps captured
  /// bindings in. Its parent environment is in `prototype`, and its slots
  /// are the inline and overflow slots, with no shape.
  case environment
  /// A Proxy exotic object (10.5) whose target has no [[Call]].
  case proxy
  /// A Proxy exotic object whose target has [[Call]]: so does the proxy.
  case callableProxy

  /// Whether the kind has [[Call]].
  var isCallable: Bool {
    switch self {
    case .boundFunction, .callableProxy, .function, .hostFunction: true
    case .array, .environment, .mappedArguments, .ordinary, .proxy, .typedArray: false
    }
  }

  var isProxy: Bool {
    self == .proxy || self == .callableProxy
  }
}

/// An object cell: its internal slots and its first slots of named
/// properties, inline. Everything larger lives in side tables named from
/// here, so the row stays fixed-size and plain bits.
struct ObjectRow {
  static let inlineSlotCount = 4

  var kind: ObjectKind
  /// [[Extensible]].
  var extensible = true
  /// [[Prototype]]: an object or null.
  var prototype: JSValue
  /// The shape of the named properties, unless `dictionary` is set.
  var shape = ShapeTree.emptyShape
  /// The named properties in dictionary mode, or `SideTable.none`.
  var dictionary = SideTable<PropertyDictionary>.none
  /// Slots past the inline ones, or `SideTable.none`.
  var overflow = SideTable<[JSValue]>.none
  /// The element store, or `SideTable.none` until the first index property.
  var elements = SideTable<ElementStore>.none
  /// The internal slots of a function of any kind, or `SideTable.none`.
  var callable = SideTable<CallableSlots>.none
  /// Whether `JSHeap.internalSlots` has an entry for the object, so reading,
  /// tracing, or sweeping one without skips the dictionary.
  var hasInternalSlots = false
  /// Whether `JSHeap.hostData` has an entry for the object.
  var hasHostData = false
  /// [[IsHTMLDDA]] (B.3.6): `document.all`'s quirk.
  var isHTMLDDA = false
  var slots = InlineArray<4, JSValue>(repeating: .undefined)

  var isDictionaryMode: Bool { dictionary != SideTable<PropertyDictionary>.none }

  static let dead = Self(kind: .ordinary, prototype: .null)
}

extension JSHeap {
  /// OrdinaryObjectCreate ( proto ): a new ordinary, extensible object with
  /// no properties.
  ///
  /// ECMA-262 section 10.1.12: <https://tc39.es/ecma262/#sec-ordinaryobjectcreate>
  public mutating func makeObject(prototype: JSObject?) -> JSObject {
    makeObject(kind: .ordinary, prototype: prototype)
  }

  mutating func makeObject(kind: ObjectKind, prototype: JSObject?) -> JSObject {
    noteAllocation()
    let row = ObjectRow(kind: kind, prototype: prototype.map(JSValue.object) ?? .null)
    return JSObject(index: objects.allocate(row))
  }

  /// Whether the object is an Array exotic object.
  public func isArray(_ object: JSObject) -> Bool {
    objects[object.index].kind == .array
  }

  /// Data the embedder attaches to an object, such as the `NodeID` a DOM
  /// wrapper stands for. The collector shows it to the embedder's tracer.
  public func hostData(of object: JSObject) -> UInt64? {
    guard objects[object.index].hasHostData else { return nil }
    return hostData[object.index]
  }

  public mutating func setHostData(_ data: UInt64?, of object: JSObject) {
    precondition(objects.isLive(object.index), "Host data for a dead object")
    hostData[object.index] = data
    objects[object.index].hasHostData = data != nil
  }

  /// The one place every store of a reference into an object passes. Empty
  /// while the collector is a stop-the-world mark-sweep; a generational
  /// collector records old-to-young stores here, and an incremental one
  /// shades the stored value.
  @inline(__always)
  mutating func writeBarrier(_ object: JSObject, storing value: JSValue) {}
}
