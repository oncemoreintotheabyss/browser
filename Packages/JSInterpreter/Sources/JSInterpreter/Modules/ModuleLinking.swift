/// Linking: a depth-first search over the module graph that initializes
/// each module's environment once its dependencies are linked, a strongly
/// connected component at a time.
///
/// ECMA-262 section 16.2.1.6.1.1: <https://tc39.es/ecma262/#sec-moduledeclarationlinking>
extension JSRuntime {
  /// Link ( ): on an error, every module it was linking goes back to
  /// unlinked.
  mutating func link(_ module: Int) throws(JSThrow) {
    var stack: [Int] = []
    do {
      _ = try innerModuleLinking(module, &stack, 0)
    } catch {
      for linking in stack { modules[linking].status = .unlinked }
      throw error
    }
  }

  /// InnerModuleLinking ( module, stack, index ).
  ///
  /// ECMA-262 section 16.2.1.6.1.1.1: <https://tc39.es/ecma262/#sec-InnerModuleLinking>
  private mutating func innerModuleLinking(_ module: Int, _ stack: inout [Int], _ start: Int)
    throws(JSThrow) -> Int
  {
    switch modules[module].status {
    case .linking, .linked, .evaluatingAsync, .evaluated, .evaluating: return start
    case .new, .unlinked: break
    }
    modules[module].status = .linking
    modules[module].dfsIndex = start
    modules[module].dfsAncestorIndex = start
    var index = start + 1
    stack.append(module)
    for required in modules[module].requested {
      index = try innerModuleLinking(required, &stack, index)
      if modules[required].status == .linking {
        modules[module].dfsAncestorIndex = min(
          modules[module].dfsAncestorIndex, modules[required].dfsAncestorIndex)
      }
    }
    try initializeEnvironment(module)
    if modules[module].dfsAncestorIndex == modules[module].dfsIndex {
      while let done = stack.popLast() {
        modules[done].status = .linked
        if done == module { break }
      }
    }
    return index
  }
}
