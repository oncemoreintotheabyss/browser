import JSBytecode
import JSHeap

/// The global environment of a realm: an object record (the global object)
/// and a declarative record for top-level `let`, `const`, and `class`, which
/// a realm keeps as properties of a hidden object: empty while in the
/// temporal dead zone, read-only for a constant.
///
/// Each `getGlobal` and `setGlobal` has an inline cache that is either the
/// hidden object's slot or the global object's. A binding of the hidden
/// object wins, so the hidden object is checked first; and a cached slot of
/// the global object stays right because the hidden object only gains names
/// in `declareGlobals`, which empties every cache.
///
/// ECMA-262 section 9.1.1.4: <https://tc39.es/ecma262/#sec-global-environment-records>
extension JSRuntime {
  func realmIndex(_ state: ExecutionState) -> Int {
    state.realm
  }

  func realm(_ state: ExecutionState) -> Realm {
    realms[realmIndex(state)]
  }

  /// ResolveBinding and GetValue for a name no scope declares.
  mutating func getGlobal(_ name: NameIndex, _ state: ExecutionState, orUndefined: Bool)
    throws(JSThrow) -> JSValue
  {
    let cache = state.cacheBase + state.next - 1
    let lexicals = realms[state.realm].lexicals
    let global = realms[state.realm].globalObject
    if let cached = caches[cache]?.property {
      if let value = heap.cachedValue(of: lexicals, cached) {
        if value.isEmpty { throw uninitialized(name, state) }
        return value
      }
      if let value = heap.cachedValue(of: global, cached) { return value }
    }
    let key = key(name, state)
    if let lexical = heap.getOwnProperty(lexicals, key) {
      let value = lexical.value ?? .undefined
      if value.isEmpty { throw uninitialized(name, state) }
      caches[cache] = heap.cacheableProperty(lexicals, key).map(InlineCache.property)
      return value
    }
    if try hasProperty(global, key) {
      caches[cache] = heap.cacheableProperty(global, key).map(InlineCache.property)
      return try get(global, key, receiver: .object(global))
    }
    if orUndefined { return .undefined }
    throw makeError(.referenceError, "\(nameText(name, state)) is not defined")
  }

  mutating func uninitialized(_ name: NameIndex, _ state: ExecutionState) -> JSThrow {
    makeError(.referenceError, "Cannot access '\(nameText(name, state))' before initialization")
  }

  /// PutValue to a name no scope declares: the declarative record's
  /// binding, or a property of the global object (which a sloppy mode
  /// assignment creates).
  mutating func setGlobal(_ name: NameIndex, _ value: JSValue, _ state: ExecutionState)
    throws(JSThrow)
  {
    let cache = state.cacheBase + state.next - 1
    let lexicals = realms[state.realm].lexicals
    let global = realms[state.realm].globalObject
    if let cached = caches[cache]?.property, cached.isWritable {
      if let current = heap.cachedValue(of: lexicals, cached), !current.isEmpty {
        _ = heap.setCachedValue(value, of: lexicals, cached)
        return
      }
      if heap.setCachedValue(value, of: global, cached) { return }
    }
    let key = key(name, state)
    if let lexical = heap.getOwnProperty(lexicals, key) {
      if lexical.value?.isEmpty ?? true { throw uninitialized(name, state) }
      if lexical.writable != true {
        throw makeError(.typeError, "Assignment to constant variable '\(nameText(name, state))'")
      }
      _ = try? heap.set(lexicals, key, value)
      caches[cache] = heap.cacheableProperty(lexicals, key).map(InlineCache.property)
      return
    }
    let isStrict = isStrict(state)
    if isStrict, try !hasProperty(global, key) {
      throw makeError(.referenceError, "\(nameText(name, state)) is not defined")
    }
    try putValue(.object(global), key, value, isStrict: isStrict)
    caches[cache] = heap.cacheableProperty(global, key).map(InlineCache.property)
  }

  /// HasBinding of the global environment: the declarative record's
  /// binding, or a property of the global object.
  ///
  /// ECMA-262 section 9.1.1.4.1: <https://tc39.es/ecma262/#sec-global-environment-records-hasbinding-n>
  mutating func hasGlobalBinding(_ key: PropertyKey, _ state: ExecutionState) throws(JSThrow)
    -> Bool
  {
    if heap.getOwnProperty(realms[state.realm].lexicals, key) != nil { return true }
    return try hasProperty(realms[state.realm].globalObject, key)
  }

  mutating func initializeGlobalLexical(
    _ key: PropertyKey, _ value: JSValue, _ state: ExecutionState
  ) {
    _ = try? heap.defineOwnProperty(
      realms[state.realm].lexicals, key, PropertyDescriptor(value: value))
  }

  /// CreateGlobalFunctionBinding ( N, V, false ).
  ///
  /// ECMA-262 section 9.1.1.4.18: <https://tc39.es/ecma262/#sec-createglobalfunctionbinding>
  mutating func defineGlobalFunction(_ key: PropertyKey, _ value: JSValue, _ state: ExecutionState)
    throws(JSThrow)
  {
    let global = realm(state).globalObject
    let existing = heap.getOwnProperty(global, key)
    // Eval code's functions are deletable: CreateGlobalFunctionBinding with D true.
    let deletable = codes[state.codeID].block.globals.isEval
    let descriptor =
      existing == nil || existing?.configurable == true
      ? PropertyDescriptor.data(value, writable: true, enumerable: true, configurable: deletable)
      : PropertyDescriptor(value: value)
    do {
      try heap.defineOwnProperty(global, key, descriptor)
    } catch {
      throw objectOperationError(error)
    }
    try putValue(.object(global), key, value, isStrict: false)
  }

  /// `delete name` in sloppy mode code (DeleteBinding of the global
  /// environment).
  mutating func deleteGlobal(_ key: PropertyKey, _ state: ExecutionState) throws(JSThrow) -> Bool {
    let realm = realm(state)
    if heap.getOwnProperty(realm.lexicals, key) != nil { return false }
    guard heap.getOwnProperty(realm.globalObject, key) != nil else { return true }
    return heap.delete(realm.globalObject, key)
  }
}
