import JSParser

/// Tagged templates: EvaluateCall with the template object and the
/// substitutions as arguments (ECMA-262 section 13.3.11).
extension FunctionCompiler {
  mutating func compileTaggedTemplate(
    _ tag: JSNodeID,
    _ quasi: JSNodeID,
    into destination: Register,
    at node: JSNodeID
  ) throws(JSCompileError) {
    guard case .templateLiteral(let quasis, let expressions) = tree[quasi].kind else { return }
    let mark = nextRegister
    let first = allocate(3 + Int(expressions.count))
    try compileCallee(tag, into: first)
    code.templates.append(templateStrings(quasis))
    emit(.getTemplateObject(first.advanced(by: 2), UInt32(code.templates.count - 1)))
    for (offset, expression) in tree[expressions].enumerated() {
      try compileExpression(expression, into: first.advanced(by: 3 + offset))
    }
    noteLocation(of: node)
    emit(.call(destination, first, UInt16(expressions.count + 1)))
    release(to: mark)
  }

  private func templateStrings(_ quasis: JSNodeList) -> TemplateStrings {
    var strings = TemplateStrings(cooked: [], raw: [])
    for piece in tree[quasis] {
      guard case .templateElement(let cooked, let raw, _) = tree[piece].kind else { continue }
      strings.cooked.append(cooked.map { tree.string($0) })
      strings.raw.append(tree.string(raw))
    }
    return strings
  }
}
