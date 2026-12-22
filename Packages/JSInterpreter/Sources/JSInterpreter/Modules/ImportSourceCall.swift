import JSBytecode
import JSHeap

/// `import.source(specifier)` (the source phase imports proposal).
extension JSRuntime {
  /// EvaluateImportCall's steps after its argument, with phase source: a
  /// promise of the module's source object. Every module here is a Source
  /// Text Module Record or a JSON module, whose GetModuleSource throws a
  /// SyntaxError, so once the module loads the promise rejects with one.
  ///
  /// Source phase imports: <https://tc39.es/proposal-source-phase-imports/#sec-ContinueDynamicImport>
  mutating func importSourceCall(_ specifier: JSValue, _ state: ExecutionState) -> JSObject {
    let promise = makePromise(prototype: realm(state)[.promisePrototype])
    let root = heap.makePersistentRoot(.object(promise))
    defer { heap.releasePersistentRoot(root) }
    do throws(JSThrow) {
      let specifierString = heap.repairedSwiftString(of: try toString(specifier))
      let request = ModuleRequest(specifier: specifierString, attributes: [])
      _ = try loadImportedModule(
        request, referrer: codes[state.codeID].referrer, realm: state.realm)
      throw makeError(.syntaxError, "A source text module has no source phase")
    } catch {
      rejectPromise(promise, error.value)
    }
    return promise
  }
}
