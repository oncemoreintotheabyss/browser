import JSHeap

/// Module namespace exotic objects (`import * as ns`). A namespace is a
/// heap proxy whose handler is never seen by script: an object with
/// `InternalSlotKind.moduleNamespace` slots (the module's number, then its
/// export names in order) and, for each export name, a property holding
/// the import cell of the binding it resolves to. The proxy's internal
/// methods see that handler and run the namespace's own, below, instead of
/// traps; its target holds @@toStringTag and the symbol-keyed rest.
///
/// ECMA-262 section 10.4.6: <https://tc39.es/ecma262/#sec-module-namespace-exotic-objects>
extension JSRuntime {
  /// GetModuleNamespace ( module ): made once, with the names it exports
  /// that resolve to one binding, in code unit order.
  ///
  /// ECMA-262 section 16.2.1.11: <https://tc39.es/ecma262/#sec-getmodulenamespace>
  mutating func moduleNamespace(_ module: Int) -> JSObject {
    if let namespace = modules[module].namespace { return namespace }
    var names: [(String, ResolvedBinding)] = []
    for name in exportedNames(module) {
      if case .resolved(let binding) = resolveExport(module, name) { names.append((name, binding)) }
    }
    names.sort { $0.0.utf16.lexicographicallyPrecedes($1.0.utf16) }
    let target = heap.makeObject(prototype: nil)
    _ = try? heap.defineOwnProperty(
      target, .symbol(symbols.toStringTag),
      .data(
        .string(heap.makeString("Module")), writable: false, enumerable: false,
        configurable: false))
    _ = heap.preventExtensions(target)
    let nameValues = names.map { JSValue.string(heap.makeString($0.0)) }
    let handler = heap.makeObject(prototype: nil)
    heap.setInternalSlots(
      InternalSlots(
        kind: InternalSlotKind.moduleNamespace.rawValue,
        values: [.number(Double(module))] + nameValues),
      of: handler)
    let namespace = heap.makeProxy(target: target, handler: handler, call: nil)
    _ = heap.makePersistentRoot(.object(namespace))
    modules[module].namespace = namespace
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
    if key.symbol != nil { return try get(namespaceTarget(proxy), key, receiver: .object(proxy)) }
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
    if key.symbol != nil { return heap.getOwnProperty(namespaceTarget(proxy), key) }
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
    if key.symbol != nil {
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
  func namespaceHasProperty(_ proxy: JSObject, _ handler: JSObject, _ key: PropertyKey) -> Bool {
    if key.symbol != nil { return heap.getOwnProperty(namespaceTarget(proxy), key) != nil }
    return exportCell(handler, key) != nil
  }

  /// [[Delete]]: an export cannot be deleted; anything else can, since it
  /// is not there.
  mutating func namespaceDelete(_ proxy: JSObject, _ handler: JSObject, _ key: PropertyKey)
    -> Bool
  {
    if key.symbol != nil { return heap.delete(namespaceTarget(proxy), key) }
    return exportCell(handler, key) == nil
  }

  /// [[OwnPropertyKeys]]: the export names in order, then the symbols.
  mutating func namespaceOwnPropertyKeys(_ proxy: JSObject, _ handler: JSObject) -> [PropertyKey] {
    let names = heap.internalSlots(of: handler)?.values.dropFirst() ?? []
    var keys: [PropertyKey] = []
    for name in names {
      if let string = name.string { keys.append(heap.propertyKey(string)) }
    }
    keys += heap.ownPropertyKeys(namespaceTarget(proxy)).filter { $0.symbol != nil }
    return keys
  }
}
