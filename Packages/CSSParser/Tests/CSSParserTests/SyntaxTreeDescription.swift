import CSSParser

/// Writes what the parser produces as indented text, one construct per line,
/// for the parser fixtures.
///
/// Component values are shown by their source text, each in `‹›` after what
/// it is. That shows where the parser drew the lines; what the tokens inside
/// are is the tokenizer fixtures' business.
struct SyntaxTreeDescription {
  /// The UTF-8 of the text that was parsed.
  let source: [UInt8]
  private(set) var text = ""

  init(source: String) {
    self.source = Array(source.utf8)
  }

  mutating func append(_ rules: [CSSRule], indentation: Int = 0) {
    for rule in rules {
      append(rule, indentation: indentation)
    }
  }

  mutating func append(_ rule: CSSRule, indentation: Int = 0) {
    switch rule {
    case .atRule(let atRule):
      let block = atRule.childRules == nil ? " no block" : ""
      appendLine(
        "at-rule \(atRule.sourceRange) \(atRule.name)\(block) prelude: \(list(atRule.prelude))",
        indentation: indentation)
      append(atRule.childRules ?? [], indentation: indentation + 1)
    case .nestedDeclarations(let declarations):
      appendLine("nested-declarations", indentation: indentation)
      append(declarations, indentation: indentation + 1)
    case .qualifiedRule(let qualifiedRule):
      appendLine(
        "qualified-rule \(qualifiedRule.sourceRange) prelude: \(list(qualifiedRule.prelude))",
        indentation: indentation)
      append(qualifiedRule.declarations, indentation: indentation + 1)
      append(qualifiedRule.childRules, indentation: indentation + 1)
    }
  }

  mutating func append(_ declarations: [CSSDeclaration], indentation: Int = 0) {
    for declaration in declarations {
      append(declaration, indentation: indentation)
    }
  }

  mutating func append(_ declaration: CSSDeclaration, indentation: Int = 0) {
    let important = declaration.isImportant ? " important" : ""
    let originalText = declaration.originalText.map { " original text: ‹\($0)›" } ?? ""
    appendLine(
      "declaration \(declaration.sourceRange) \(declaration.name)\(important)"
        + " value: \(list(declaration.value))\(originalText)",
      indentation: indentation)
  }

  mutating func append(_ errors: [CSSParseError]) {
    for error in errors {
      appendLine("error at \(error.offset): \(error.kind)", indentation: 0)
    }
  }

  mutating func appendLine(_ line: String, indentation: Int) {
    text += String(repeating: "  ", count: indentation) + line + "\n"
  }

  private func list(_ values: [CSSComponentValue]) -> String {
    values.isEmpty ? "none" : values.map(item).joined(separator: " ")
  }

  private func item(_ value: CSSComponentValue) -> String {
    let sourceText = String(bytes: source[value.sourceRange], encoding: .utf8) ?? ""
    return switch value {
    case .block: "block‹\(sourceText)›"
    case .function: "function‹\(sourceText)›"
    case .token(let token):
      if case .unicodeRange(let start, let end) = token.kind {
        "unicode-range‹\(start)-\(end)›"
      } else if token.kind == .whitespace {
        "whitespace"
      } else {
        "token‹\(sourceText)›"
      }
    }
  }
}
