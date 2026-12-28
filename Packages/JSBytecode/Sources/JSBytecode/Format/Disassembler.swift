extension CodeBlock {
  /// A deterministic text form of the code and every function inside it, for
  /// tests and for reading.
  public func disassembly() -> String {
    var lines: [String] = []
    appendDisassembly(to: &lines, indent: "")
    return lines.joined(separator: "\n") + "\n"
  }

  private func appendDisassembly(to lines: inout [String], indent: String) {
    let title = String(decoding: name, as: UTF16.self)
    lines.append(
      "\(indent)\(kind.rawValue) \"\(title)\" \(flagNames) length \(length) parameters "
        + "\(parameterCount) registers \(registerCount)")
    appendRegisters(to: &lines, indent: indent)
    for (position, instruction) in instructions.enumerated() {
      lines.append("\(indent)  \(position) \(Self.text(of: instruction))")
    }
    for (index, constant) in constants.enumerated() {
      lines.append("\(indent)  c\(index) = \(Self.text(of: constant))")
    }
    for (index, name) in names.enumerated() {
      lines.append("\(indent)  n\(index) = \(String(decoding: name, as: UTF16.self))")
    }
    for (index, template) in templates.enumerated() {
      lines.append("\(indent)  t\(index) = \(Self.text(of: template))")
    }
    for handler in handlers {
      lines.append(
        "\(indent)  handler [\(handler.start), \(handler.end)) -> \(handler.handler) in "
          + "\(handler.register)")
    }
    for range in strictRanges {
      lines.append("\(indent)  strict [\(range.start), \(range.end))")
    }
    for (index, site) in directEvalSites.enumerated() {
      lines.append("\(indent)  e\(index) = \(Self.text(of: site))")
    }
    appendGlobals(to: &lines, indent: indent)
    if let module { module.appendDisassembly(to: &lines, indent: indent) }
    for (index, function) in functions.enumerated() {
      lines.append("\(indent)  f\(index):")
      function.appendDisassembly(to: &lines, indent: indent + "    ")
    }
  }

  private func appendGlobals(to lines: inout [String], indent: String) {
    if globals.isEval {
      lines.append("\(indent)  indirect eval")
    }
    if !globals.variables.isEmpty {
      lines.append(
        "\(indent)  global var \(globals.variables.map(\.description).joined(separator: " "))")
    }
    if !globals.functions.isEmpty {
      lines.append(
        "\(indent)  global function \(globals.functions.map(\.description).joined(separator: " "))")
    }
    if !globals.lexicals.isEmpty {
      let lexicals = globals.lexicals.map { ($0.isConstant ? "const " : "let ") + "\($0.name)" }
      lines.append("\(indent)  global \(lexicals.joined(separator: ", "))")
    }
  }

  /// The registers set aside for the interpreter to fill.
  private func appendRegisters(to lines: inout [String], indent: String) {
    if let argumentsRegister { lines.append("\(indent)  arguments in \(argumentsRegister)") }
    if let restRegister { lines.append("\(indent)  rest in \(restRegister)") }
    if let thisCellRegister { lines.append("\(indent)  this cell in \(thisCellRegister)") }
  }

  private var flagNames: String {
    var names: [String] = []
    if flags.contains(.strict) { names.append("strict") }
    if flags.contains(.constructor) { names.append("constructor") }
    if flags.contains(.usesThis) { names.append("usesThis") }
    if flags.contains(.derived) { names.append("derived") }
    if flags.contains(.async) { names.append("async") }
    if flags.contains(.mappedArguments) { names.append("mappedArguments") }
    if flags.contains(.sharesThis) { names.append("sharesThis") }
    return "[" + names.joined(separator: ", ") + "]"
  }

  static func text(of instruction: Instruction) -> String {
    String(describing: instruction)
  }

  static func text(of template: TemplateStrings) -> String {
    let cooked = template.cooked.map { $0.map { quoted($0) } ?? "undefined" }
    let raw = template.raw.map { quoted($0) }
    return "cooked [\(cooked.joined(separator: ", "))] raw [\(raw.joined(separator: ", "))]"
  }

  /// `strict in r4: {a 0 variable, b 1 lexical} {with}`: the environment
  /// register, then each scope innermost first.
  static func text(of site: DirectEvalSite) -> String {
    let scopes = site.scopes.map { scope in
      let bindings = scope.bindings.map {
        "\(String(decoding: $0.name, as: UTF16.self)) \($0.slot) \($0.kind.rawValue)"
      }
      let variables = scope.evalVariablesSlot.map { ["eval variables \($0)"] } ?? []
      return "{" + (scope.isWith ? ["with"] : bindings + variables).joined(separator: ", ") + "}"
    }
    var words = [site.isStrict ? "strict" : "sloppy"]
    if site.isInTailPosition { words.append("tail") }
    if site.isInParameters { words.append("parameters") }
    if site.declaresVariablesGlobally { words.append("global") }
    words += allowanceNames(site.allowances)
    return ([words.joined(separator: " ") + " in \(site.environment):"] + scopes)
      .joined(separator: " ")
  }

  private static func allowanceNames(_ allowances: DirectEvalAllowances) -> [String] {
    var names: [String] = []
    if allowances.contains(.newTarget) { names.append("newTarget") }
    if allowances.contains(.superProperty) { names.append("superProperty") }
    if allowances.contains(.superCall) { names.append("superCall") }
    if allowances.contains(.forbidsArguments) { names.append("forbidsArguments") }
    return names
  }

  private static func quoted(_ units: [UInt16]) -> String {
    "\"\(String(decoding: units, as: UTF16.self))\""
  }

  static func text(of constant: Constant) -> String {
    switch constant {
    case .number(let number): "\(number)"
    case .string(let units): "\"\(String(decoding: units, as: UTF16.self))\""
    case .bigInt(let digits, let radix): "\(digits)n (radix \(radix))"
    }
  }
}
