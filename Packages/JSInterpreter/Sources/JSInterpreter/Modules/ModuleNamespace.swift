import JSHeap

/// Module namespace exotic objects (`import * as ns`). A namespace is a
/// heap proxy whose handler is never seen by script: an object with
/// `InternalSlotKind.moduleNamespace` slots (the module's number, whether
/// the namespace is deferred, then its export names in order) and, for
/// each export name, a property holding the import cell of the binding it
/// resolves to. The proxy's internal methods see that handler and run the
/// namespace's own, below, instead of traps; its target holds
/// @@toStringTag and the symbol-keyed rest.
///
/// A deferred namespace (`import defer * as ns`, the deferred import
/// evaluation proposal) is a second namespace of the same module whose
/// methods evaluate the module before they look at an export name; for it
/// `then` is treated as a symbol, so that it is not a thenable that
/// evaluates its module when a promise is resolved with it.
///
/// ECMA-262 section 10.4.6: <https://tc39.es/ecma262/#sec-module-namespace-exotic-objects>
/// Deferred namespaces: <https://tc39.es/proposal-defer-import-eval/#sec-module-namespace-exotic-objects>
extension JSRuntime {
  static let namespaceModuleSlot = 0
  static let namespaceDeferredSlot = 1
  static let namespaceFirstNameSlot = 2

  /// GetModuleNamespace ( module, phase ): made once per phase, with the
  /// names it exports that resolve to one binding, in code unit order.
  ///
  /// ECMA-262 section 16.2.1.11: <https://tc39.es/ecma262/#sec-getmodulenamespace>
  mutating func moduleNamespace(_ module: Int, isDeferred: Bool = false) -> JSObject {
    let existing = isDeferred ? modules[module].deferredNamespace : modules[module].namespace
    if let existing { return existing }
    var names: [(String, ResolvedBinding)] = []
    for name in exportedNames(module) {
      if case .resolved(let binding) = resolveExport(module, name) { names.append((name, binding)) }
    }
    names.sort { $0.0.utf16.lexicographicallyPrecedes($1.0.utf16) }
    let target = heap.makeObject(prototype: nil)
    let tag = isDeferred ? "Deferred Module" : "Module"
    _ = try? heap.defineOwnProperty(
      target, .symbol(symbols.toStringTag),
      .data(.string(heap.makeString(tag)), writable: false, enumerable: false, configurable: false))
    _ = heap.preventExtensions(target)
    let nameValues = names.map { JSValue.string(heap.makeString($0.0)) }
    let handler = heap.makeObject(prototype: nil)
    heap.setInternalSlots(
      InternalSlots(
        kind: InternalSlotKind.moduleNamespace.rawValue,
        values: [.number(Double(module)), .boolean(isDeferred)] + nameValues),
      of: handler)
    let namespace = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.makePersistentRoot(.object(namespace))
    if isDeferred {
      modules[module].deferredNamespace = namespace
    } else {
      modules[module].namespace = namespace
    }
    for (name, binding) in names {
      let cell = importCell(for: binding)
      _ = try? heap.defineOwnProperty(
        handler, heap.propertyKey(name),
        .data(.object(cell), writable: false, enumerable: false, configurable: false))
    }
    return namespace
  }

  /// The handler of a module namespace, if the proxy is one.
  func namespaceHandler(_ proxy: JSObject) -> JSObject? {
    guard let handler = heap.proxySlots(of: proxy)?.handler,
      heap.internalSlots(of: handler)?.kind == InternalSlotKind.moduleNamespace.rawValue
    else { return nil }
    return handler
  }

  /// The namespace's target, which holds its symbol-keyed properties.
  func namespaceTarget(_ proxy: JSObject) -> JSObject {
    heap.proxySlots(of: proxy)?.target ?? proxy
  }

  /// IsSymbolLikeNamespaceKey: a symbol, or `then` on a deferred
  /// namespace. Such a key is the target's ordinary property.
  func isSymbolLike(_ key: PropertyKey, _ handler: JSObject) -> Bool {
    key.symbol != nil || (isDeferredNamespace(handler) && key == keys.then)
  }

  /// GetModuleExportsList's first step: a deferred namespace's module is
  /// evaluated before its exports are looked at.
  mutating func evaluateIfDeferred(_ handler: JSObject) throws(JSThrow) {
    guard isDeferredNamespace(handler),
      let module = heap.internalSlots(of: handler)?.values[Self.namespaceModuleSlot].number
    else { return }
    try ensureDeferredNamespaceEvaluation(Int(module))
  }

  private func isDeferredNamespace(_ handler: JSObject) -> Bool {
    heap.internalSlots(of: handler)?.values[Self.namespaceDeferredSlot].boolean ?? false
  }

  /// The cell of an export name, or nil if the namespace does not export
  /// it.
  func exportCell(_ handler: JSObject, _ key: PropertyKey) -> JSObject? {
    guard key.symbol == nil, case .value(let cell) = heap.get(handler, key) else { return nil }
    return cell.object
  }

  /// [[Get]] of an export name: the binding's value, which throws a
  /// ReferenceError while it is uninitialized.
  mutating func namespaceGet(_ proxy: JSObject, _ handler: JSObject, _ key: PropertyKey)
    throws(JSThrow) -> JSValue
  {
    if isSymbolLike(key, handler) {
      return try get(namespaceTarget(proxy), key, receiver: .object(proxy))
    }
    try evaluateIfDeferred(handler)
    guard let cell = exportCell(handler, key) else { return .undefined }
    let value = importedValue(cell)
    if value.isEmpty {
      let name = heap.value(of: key).string.map { heap.repairedSwiftString(of: $0) } ?? ""
      throw makeError(.referenceError, "Cannot access '\(name)' before initialization")
    }
    return value
  }

  /// [[GetOwnProperty]]: an export is a writable, enumerable,
  /// non-configurable data property holding the binding's value.
  mutating func namespaceGetOwnProperty(
    _ proxy: JSObject,
    _ handler: JSObject,
    _ key: PropertyKey
  ) throws(JSThrow) -> PropertyDescriptor? {
    if isSymbolLike(key, handler) { return heap.getOwnProperty(namespaceTarget(proxy), key) }
    try evaluateIfDeferred(handler)
    guard exportCell(handler, key) != nil else { return nil }
    let value = try namespaceGet(proxy, handler, key)
    return .data(value, writable: true, enumerable: true, configurable: false)
  }

  /// [[DefineOwnProperty]]: true only for a descriptor the export's
  /// property already satisfies.
  mutating func namespaceDefineOwnProperty(
    _ proxy: JSObject,
    _ handler: JSObject,
    _ key: PropertyKey,
    _ descriptor: PropertyDescriptor
  ) throws(JSThrow) -> Bool {
    if isSymbolLike(key, handler) {
      return (try? heap.defineOwnProperty(namespaceTarget(proxy), key, descriptor)) ?? false
    }
    guard let current = try namespaceGetOwnProperty(proxy, handler, key) else { return false }
    if descriptor.configurable == true || descriptor.enumerable == false
      || descriptor.isAccessorDescriptor || descriptor.writable == false
    {
      return false
    }
    if let value = descriptor.value, let currentValue = current.value {
      return heap.sameValue(value, currentValue)
    }
    return true
  }

  /// [[HasProperty]].
  mutating func namespaceHasProperty(_ proxy: JSObject, _ handler: JSObject, _ key: PropertyKey)
    throws(JSThrow) -> Bool
  {
    if isSymbolLike(key, handler) {
      return heap.getOwnProperty(namespaceTarget(proxy), key) != nil
    }
    try evaluateIfDeferred(handler)
    return exportCell(handler, key) != nil
  }

  /// [[Delete]]: an export cannot be deleted; anything else can, since it
  /// is not there.
  mutating func namespaceDelete(_ proxy: JSObject, _ handler: JSObject, _ key: PropertyKey)
    throws(JSThrow) -> Bool
  {
    if isSymbolLike(key, handler) { return heap.delete(namespaceTarget(proxy), key) }
    try evaluateIfDeferred(handler)
    return exportCell(handler, key) == nil
  }

  /// [[OwnPropertyKeys]]: the export names in order, then the symbols.
  mutating func namespaceOwnPropertyKeys(_ proxy: JSObject, _ handler: JSObject)
    throws(JSThrow) -> [PropertyKey]
  {
    try evaluateIfDeferred(handler)
    let names = heap.internalSlots(of: handler)?.values.dropFirst(Self.namespaceFirstNameSlot) ?? []
    var keys: [PropertyKey] = []
    for name in names {
      if let string = name.string { keys.append(heap.propertyKey(string)) }
    }
    keys += heap.ownPropertyKeys(namespaceTarget(proxy)).filter { $0.symbol != nil }
    return keys
  }
}
