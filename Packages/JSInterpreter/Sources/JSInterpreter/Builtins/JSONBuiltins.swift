import JSHeap

/// The JSON object and JSON.parse (ECMA-262 sections 25.5 and 25.5.1).
extension JSRuntime {
  mutating func installJSONBuiltins(_ context: inout RealmContext) {
    let json = heap.makeObject(prototype: context.realm.objectPrototype)
    defineBuiltinProperty(context.realm.globalObject, heap.propertyKey("JSON"), .object(json))
    defineToStringTag(json, "JSON")
    defineMethod(json, "isRawJSON", 1, context, Self.jsonIsRawJSON)
    defineMethod(json, "parse", 2, context, Self.jsonParse)
    defineMethod(json, "rawJSON", 1, context, Self.jsonRawJSON)
    defineMethod(json, "stringify", 3, context, Self.jsonStringify)
  }

  /// JSON.parse ( text [ , reviver ] ).
  ///
  /// ECMA-262 section 25.5.1: <https://tc39.es/ecma262/#sec-json.parse>
  static func jsonParse(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow) -> JSValue {
    let units = try runtime.stringUnits(runtime.argument(call, 0))
    var parser = JSONParser(units)
    let reviver = runtime.argument(call, 1)
    parser.keepsRecords = runtime.heap.isCallable(reviver)
    let value: JSValue
    do {
      value = try parser.parseText(&runtime)
    } catch {
      throw runtime.makeError(.syntaxError, "JSON.parse: \(error.message)")
    }
    guard parser.keepsRecords else { return value }
    let scope = runtime.heap.openRootScope()
    defer { runtime.heap.closeRootScope(scope) }
    for recordValue in parser.recordValues { _ = runtime.heap.root(recordValue) }
    let root = runtime.heap.makeObject(prototype: runtime.currentRealm.objectPrototype)
    _ = runtime.heap.root(.object(root))
    let emptyKey = runtime.heap.propertyKey(runtime.heap.makeString(""))
    try runtime.createDataPropertyOrThrow(root, emptyKey, value)
    return try runtime.internalizeJSONProperty(root, emptyKey, reviver, parser.record)
  }

  /// InternalizeJSONProperty ( holder, name, reviver, parseRecord ): the
  /// reviver called on every value, innermost first, with a context
  /// holding the source text of a primitive it has not replaced, deleting
  /// the properties it returns undefined for.
  ///
  /// ECMA-262 section 25.5.1.1: <https://tc39.es/ecma262/#sec-internalizejsonproperty>
  /// and the json-parse-with-source proposal.
  mutating func internalizeJSONProperty(
    _ holder: JSObject,
    _ name: PropertyKey,
    _ reviver: JSValue,
    _ record: JSONParseRecord?
  ) throws(JSThrow) -> JSValue {
    try countStep()
    let value = try get(holder, name, receiver: .object(holder))
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(value)
    let context = heap.makeObject(prototype: currentRealm.objectPrototype)
    _ = heap.root(.object(context))
    let matching = record.flatMap { heap.sameValue($0.value, value) ? $0 : nil }
    if let source = matching?.source, !value.isObject {
      try createDataPropertyOrThrow(context, heap.propertyKey("source"), stringValue(source))
    }
    if let object = value.object {
      try reviveMembers(of: object, reviver, matching)
    }
    let arguments = [keyValue(name), value, .object(context)]
    return try callFunction(reviver, this: .object(holder), arguments: arguments)
  }

  /// Revives every element of an array or enumerable string-keyed property
  /// of an object, giving each the record it was parsed with.
  private mutating func reviveMembers(
    of object: JSObject,
    _ reviver: JSValue,
    _ record: JSONParseRecord?
  ) throws(JSThrow) {
    guard nestedRuns < maximumNestedRuns else {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    if heap.isArray(object) {
      let elements = record?.elements ?? []
      for index in 0..<(try lengthOfArrayLike(object)) {
        let element = index < elements.count ? elements[index] : nil
        try revive(object, indexKey(index), reviver, element)
      }
    } else {
      let keys = heap.ownPropertyKeys(object).filter {
        $0.symbol == nil && heap.getOwnProperty(object, $0)?.enumerable == true
      }
      for key in keys { try revive(object, key, reviver, record?.entries[key]) }
    }
  }

  /// Replaces one property of `object` with what the reviver made of it,
  /// or deletes it when that is undefined.
  private mutating func revive(
    _ object: JSObject,
    _ key: PropertyKey,
    _ reviver: JSValue,
    _ record: JSONParseRecord?
  ) throws(JSThrow) {
    let revived = try internalizeJSONProperty(object, key, reviver, record)
    if revived.isUndefined {
      _ = heap.delete(object, key)
    } else {
      _ = try defineOwnProperty(object, key, .data(revived))
    }
  }
}
