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
    let isJSON = try isJSONModule(request)
    guard let loader = moduleLoader,
      let location = loader.resolve(request.specifier, referrer)
    else { throw makeError(.typeError, "Cannot resolve module '\(request.specifier)'") }
    // A JSON module is another module than the same file as JavaScript.
    let key = isJSON ? location + Self.jsonKeySuffix : location
    if let number = moduleNumbers[key] { return (number, false) }
    guard let source = loader.load(location) else {
      throw makeError(.typeError, "Cannot load module '\(request.specifier)'")
    }
    if isJSON { return (try addJSONModule(source, key: key, realm: realm), true) }
    return (try addModule(try compileModuleSource(source), key: key, realm: realm), true)
  }

  private static let jsonKeySuffix = "\u{0}json"

  /// Whether the request's attributes ask for a JSON module. `type` is the
  /// only attribute the host supports (AllImportAttributesSupported), and
  /// `"json"` the only type besides none.
  private mutating func isJSONModule(_ request: ModuleRequest) throws(JSThrow) -> Bool {
    var isJSON = false
    for attribute in request.attributes {
      guard attribute.key == "type" else {
        throw makeError(.syntaxError, "The import attribute '\(attribute.key)' is not supported")
      }
      guard attribute.value == "json" else {
        throw makeError(.typeError, "The module type '\(attribute.value)' is not supported")
      }
      isJSON = true
    }
    return isJSON
  }

  private mutating func compileModuleSource(_ source: String) throws(JSThrow) -> CodeBlock {
    do {
      return try Self.compileModule(source)
    } catch {
      switch error {
      case .syntax(let message): throw makeError(.syntaxError, message)
      case .unsupported(let message): throw JSThrow(.string(heap.makeString(message)))
      case .uncaught(let value): throw JSThrow(value)
      }
    }
  }

  /// A JSON module: a Synthetic Module Record whose one export, `default`,
  /// is the value of the source as JSON text (ParseJSONModule), made when
  /// it loads. It is an empty Module whose environment's one slot holds the
  /// value.
  ///
  /// ECMA-262 section 16.2.1.8.2: <https://tc39.es/ecma262/#sec-parse-json-module>
  private mutating func addJSONModule(_ source: String, key: String, realm: Int)
    throws(JSThrow) -> Int
  {
    let value: JSValue
    do {
      value = try parseJSONText(Array(source.utf16), keepsRecords: false).value
    } catch {
      throw makeError(.syntaxError, "Not a JSON module: \(error)")
    }
    var code = try compileModuleSource("")
    code.module?.slotCount = 1
    code.module?.localExports = [ModuleLocalExport(exportName: "default", slot: 0)]
    let number = try addModule(code, key: key, realm: realm)
    heap.setEnvironmentSlot(0, of: modules[number].environment, to: value)
    return number
  }
}
