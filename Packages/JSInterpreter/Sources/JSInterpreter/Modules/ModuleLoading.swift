import JSBytecode
import JSHeap
import JSParser

/// Loading: the module map, and LoadRequestedModules through the host's
/// `moduleLoader`, which here answers at once.
///
/// ECMA-262 section 16.2.1.5.1: <https://tc39.es/ecma262/#sec-LoadRequestedModules>
extension JSRuntime {
  /// Adds a compiled Module to the module map under `key`, with a new
  /// module environment whose bindings are all uninitialized. Returns its
  /// number; a key already in the map keeps its module.
  mutating func addModule(_ code: CodeBlock, key: String, realm: Int) throws(JSThrow) -> Int {
    if let number = moduleNumbers[key] { return number }
    guard let declarations = code.module else { throw makeError(.typeError, "Not a module") }
    let codeID = load(code, realm: UInt32(realm), referrer: key)
    let environment = heap.makeEnvironment(
      parent: nil, slotCount: declarations.slotCount, initialValue: .empty)
    _ = heap.makePersistentRoot(.object(environment))
    modules.append(
      ModuleRecord(
        key: key, codeID: codeID, declarations: declarations, realm: realm,
        environment: environment))
    moduleNumbers[key] = modules.count - 1
    return modules.count - 1
  }

  /// Loads every module the module requests, and theirs in turn, each
  /// once: HostLoadImportedModule for each request, answered at once.
  mutating func loadRequestedModules(_ root: Int) throws(JSThrow) {
    var pending = [root]
    while let module = pending.popLast() {
      guard modules[module].status == .new else { continue }
      var requested: [Int] = []
      for request in modules[module].declarations.requestedModules {
        let (number, isNew) = try loadImportedModule(
          request, referrer: modules[module].key, realm: modules[module].realm)
        requested.append(number)
        if isNew { pending.append(number) }
      }
      modules[module].requested = requested
      modules[module].status = .unlinked
    }
  }

  /// HostLoadImportedModule: the module a request names from the Script or
  /// Module with the key `referrer`, from the module map or parsed and
  /// compiled from the loader's source into `realm`, and whether it is new.
  mutating func loadImportedModule(_ request: ModuleRequest, referrer: String, realm: Int)
    throws(JSThrow) -> (Int, Bool)
  {
    if !request.attributes.isEmpty {
      throw JSThrow(.string(heap.makeString("Import attributes are not supported yet")))
    }
    guard let loader = moduleLoader,
      let key = loader.resolve(request.specifier, referrer)
    else { throw makeError(.typeError, "Cannot resolve module '\(request.specifier)'") }
    if let number = moduleNumbers[key] { return (number, false) }
    guard let source = loader.load(key) else {
      throw makeError(.typeError, "Cannot load module '\(request.specifier)'")
    }
    let code: CodeBlock
    do {
      code = try Self.compileModule(source)
    } catch {
      switch error {
      case .syntax(let message): throw makeError(.syntaxError, message)
      case .unsupported(let message): throw JSThrow(.string(heap.makeString(message)))
      case .uncaught(let value): throw JSThrow(value)
      }
    }
    return (try addModule(code, key: key, realm: realm), true)
  }
}
