import JSHeap
import JSNumerics

/// JSON.stringify (ECMA-262 section 25.5.2).
extension JSRuntime {
  /// The JSON Serialization Record: the replacer, the allowed keys, the
  /// indentation, and the objects being serialized (for cycles).
  struct JSONSerialization {
    var replacer = JSValue.undefined
    var propertyList: [PropertyKey]?
    var gap: [UInt16] = []
    var indent: [UInt16] = []
    var stack: [JSObject] = []
  }

  /// JSON.stringify ( value [ , replacer [ , space ] ] ).
  ///
  /// ECMA-262 section 25.5.2: <https://tc39.es/ecma262/#sec-json.stringify>
  static func jsonStringify(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    var state = JSONSerialization()
    try runtime.readReplacer(runtime.argument(call, 1), into: &state)
    state.gap = try runtime.jsonGap(runtime.argument(call, 2))
    let wrapper = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(wrapper))
    let emptyKey = runtime.heap.propertyKey(runtime.heap.makeString(""))
    try runtime.createDataPropertyOrThrow(wrapper, emptyKey, runtime.argument(call, 0))
    guard let units = try runtime.serializeJSONProperty(&state, emptyKey, wrapper) else {
      return .undefined
    }
    return runtime.stringValue(units)
  }

  /// The replacer: a function, or an array naming the keys to keep.
  private mutating func readReplacer(_ replacer: JSValue, into state: inout JSONSerialization)
    throws(JSThrow)
  {
    if heap.isCallable(replacer) {
      state.replacer = replacer
      return
    }
    guard let list = replacer.object, heap.isArray(list) else { return }
    var keys: [PropertyKey] = []
    for index in 0..<(try lengthOfArrayLike(list)) {
      try countStep()
      let item = try element(list, index)
      let isWrapper = hasSlots(item, .stringData) || hasSlots(item, .numberData)
      guard item.isString || item.isNumber || isWrapper else { continue }
      let key = heap.propertyKey(try toString(item))
      if !keys.contains(key) { keys.append(key) }
    }
    state.propertyList = keys
  }

  /// The gap from the space argument: up to ten spaces, or the first ten
  /// code units of a string.
  private mutating func jsonGap(_ value: JSValue) throws(JSThrow) -> [UInt16] {
    var space = value
    if hasSlots(space, .numberData) {
      space = .number(try toNumber(space))
    } else if hasSlots(space, .stringData) {
      space = .string(try toString(space))
    }
    if let number = space.number {
      let count = Int(min(10, max(0, toIntegerOrInfinity(number))))
      return Array(repeating: 0x20, count: count)
    }
    if let string = space.string { return Array(heap.codeUnits(of: string).prefix(10)) }
    return []
  }

  /// SerializeJSONProperty ( state, key, holder ): the text of one value,
  /// or nil when it has none (undefined, a function, a symbol).
  ///
  /// ECMA-262 section 25.5.2.2: <https://tc39.es/ecma262/#sec-serializejsonproperty>
  mutating func serializeJSONProperty(
    _ state: inout JSONSerialization,
    _ key: PropertyKey,
    _ holder: JSObject
  ) throws(JSThrow) -> [UInt16]? {
    try countStep()
    var value = try get(holder, key, receiver: .object(holder))
    let slot = heap.root(value)
    if value.isObject || value.isBigInt {
      let toJSON = try getValue(value, heap.propertyKey("toJSON"))
      if heap.isCallable(toJSON) {
        value = try callFunction(toJSON, this: value, arguments: [keyValue(key)])
        heap[slot] = value
      }
    }
    if !state.replacer.isUndefined {
      value = try callFunction(
        state.replacer, this: .object(holder), arguments: [keyValue(key), value])
      heap[slot] = value
    }
    value = try unwrapJSONPrimitive(value)
    heap[slot] = value
    return try serializeJSONValue(&state, value)
  }

  /// A Number, String, Boolean, or BigInt object stands for its primitive.
  private mutating func unwrapJSONPrimitive(_ value: JSValue) throws(JSThrow) -> JSValue {
    if hasSlots(value, .numberData) { return .number(try toNumber(value)) }
    if hasSlots(value, .stringData) { return .string(try toString(value)) }
    if let boolean = slotValue(of: value, .booleanData) { return boolean }
    if let bigInt = slotValue(of: value, .bigIntData) { return bigInt }
    return value
  }

  private mutating func serializeJSONValue(_ state: inout JSONSerialization, _ value: JSValue)
    throws(JSThrow) -> [UInt16]?
  {
    if value.isNull { return Array("null".utf16) }
    if let boolean = value.boolean { return Array((boolean ? "true" : "false").utf16) }
    if let string = value.string { return Self.quoteJSONString(heap.codeUnits(of: string)) }
    if let number = value.number {
      return number.isFinite ? Array(numberToString(number).utf16) : Array("null".utf16)
    }
    if value.isBigInt { throw makeError(.typeError, "Do not know how to serialize a BigInt") }
    if hasSlots(value, .isRawJSON) {
      return try stringUnits(getValue(value, heap.propertyKey("rawJSON")))
    }
    guard let object = value.object, !heap.isCallable(value) else { return nil }
    guard !state.stack.contains(object) else {
      throw makeError(.typeError, "Converting circular structure to JSON")
    }
    guard nestedRuns < maximumNestedRuns else {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    state.stack.append(object)
    defer { state.stack.removeLast() }
    let stepback = state.indent
    state.indent += state.gap
    defer { state.indent = stepback }
    if heap.isArray(object) { return try serializeJSONArray(&state, object) }
    return try serializeJSONObject(&state, object)
  }

  /// SerializeJSONObject ( state, value ).
  private mutating func serializeJSONObject(_ state: inout JSONSerialization, _ object: JSObject)
    throws(JSThrow) -> [UInt16]
  {
    let keys =
      state.propertyList
      ?? heap.ownPropertyKeys(object).filter {
        $0.symbol == nil && heap.getOwnProperty(object, $0)?.enumerable == true
      }
    var members: [[UInt16]] = []
    for key in keys {
      guard let text = try serializeJSONProperty(&state, key, object) else { continue }
      let name = Self.quoteJSONString(heap.codeUnits(of: try toString(keyValue(key))))
      let separator: [UInt16] = state.gap.isEmpty ? [0x3A] : [0x3A, 0x20]
      members.append(name + separator + text)
    }
    return wrapJSONMembers(members, state, open: 0x7B, close: 0x7D)
  }

  /// SerializeJSONArray ( state, value ).
  private mutating func serializeJSONArray(_ state: inout JSONSerialization, _ array: JSObject)
    throws(JSThrow) -> [UInt16]
  {
    var members: [[UInt16]] = []
    for index in 0..<(try lengthOfArrayLike(array)) {
      let text = try serializeJSONProperty(&state, indexKey(index), array)
      members.append(text ?? Array("null".utf16))
    }
    return wrapJSONMembers(members, state, open: 0x5B, close: 0x5D)
  }

  /// The members between brackets, on lines of their own when there is a
  /// gap.
  private func wrapJSONMembers(
    _ members: [[UInt16]],
    _ state: JSONSerialization,
    open: UInt16,
    close: UInt16
  ) -> [UInt16] {
    if members.isEmpty { return [open, close] }
    if state.gap.isEmpty {
      return [open] + Array(members.joined(separator: [0x2C])) + [close]
    }
    let separator: [UInt16] = [0x2C, 0x0A] + state.indent
    let stepback = Array(state.indent.dropLast(state.gap.count))
    return [open, 0x0A] + state.indent + Array(members.joined(separator: separator)) + [0x0A]
      + stepback + [close]
  }

  /// QuoteJSONString ( value ): quotes, the short escapes, `\u` for other
  /// control characters and lone surrogates.
  ///
  /// ECMA-262 section 25.5.2.3: <https://tc39.es/ecma262/#sec-quotejsonstring>
  static func quoteJSONString(_ units: some Collection<UInt16>) -> [UInt16] {
    let units = Array(units)
    var result: [UInt16] = [0x22]
    var position = 0
    while position < units.count {
      let (codePoint, count) = codePoint(in: units, at: position)
      position += count
      switch codePoint {
      case 0x08: result += Array("\\b".utf16)
      case 0x09: result += Array("\\t".utf16)
      case 0x0A: result += Array("\\n".utf16)
      case 0x0C: result += Array("\\f".utf16)
      case 0x0D: result += Array("\\r".utf16)
      case 0x22: result += Array("\\\"".utf16)
      case 0x5C: result += Array("\\\\".utf16)
      case 0..<0x20, 0xD800...0xDFFF:
        let hex = String(codePoint, radix: 16)
        result += Array(("\\u" + String(repeating: "0", count: 4 - hex.count) + hex).utf16)
      default: result += units[(position - count)..<position]
      }
    }
    return result + [0x22]
  }
}
