/// Which declaration a `variableDeclaration` is.
public enum JSVariableKind: String, Sendable, CaseIterable {
  case awaitUsing = "await using"
  case const
  case `let`
  case using
  case `var`

  /// Whether the bindings are block scoped (everything but `var`).
  public var isLexical: Bool { self != .var }
}

/// What a `property` of an object literal defines.
public enum JSPropertyKind: String, Sendable, CaseIterable {
  case getter
  case initializer
  case setter
}

/// How a `property` was written.
public struct JSPropertyFlags: OptionSet, Sendable, Hashable, CustomStringConvertible {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// The key is an expression in brackets: `{ [key]: value }`.
  public static let computed = JSPropertyFlags(rawValue: 1 << 0)

  /// The value is a method: `{ key() {} }`.
  public static let method = JSPropertyFlags(rawValue: 1 << 1)

  /// The key stands for the value too: `{ key }` or, in a pattern, `{ key = initializer }`.
  public static let shorthand = JSPropertyFlags(rawValue: 1 << 2)

  public var description: String {
    var names: [String] = []
    if contains(.computed) { names.append("computed") }
    if contains(.method) { names.append("method") }
    if contains(.shorthand) { names.append("shorthand") }
    return "[" + names.joined(separator: ", ") + "]"
  }
}

/// What a `methodDefinition` of a class defines.
public enum JSMethodKind: String, Sendable, CaseIterable {
  case constructor
  case getter
  case method
  case setter
}

/// How a class element was written.
public struct JSClassElementFlags: OptionSet, Sendable, Hashable, CustomStringConvertible {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// The key is an expression in brackets.
  public static let computed = JSClassElementFlags(rawValue: 1 << 0)

  /// The element is `static`.
  public static let isStatic = JSClassElementFlags(rawValue: 1 << 1)

  /// The field is an auto-accessor, written with `accessor` (the decorators proposal).
  public static let isAutoAccessor = JSClassElementFlags(rawValue: 1 << 2)

  public var description: String {
    var names: [String] = []
    if contains(.computed) { names.append("computed") }
    if contains(.isStatic) { names.append("static") }
    if contains(.isAutoAccessor) { names.append("accessor") }
    return "[" + names.joined(separator: ", ") + "]"
  }
}

/// Which `metaProperty` this is.
public enum JSMetaPropertyKind: String, Sendable, CaseIterable {
  case importMeta = "import.meta"
  case newTarget = "new.target"
}

/// The phase an `importExpression` or `importDeclaration` asks for:
/// `import(...)` evaluates the module, `import.defer(...)` and
/// `import defer * as ns` give a namespace that evaluates it when first used
/// (the deferred import evaluation proposal), and `import.source(...)` asks
/// for its source object (the source phase imports proposal); ESTree's
/// `phase`.
public enum JSImportPhase: String, Sendable, CaseIterable {
  case `defer`
  case evaluation
  case source
}
