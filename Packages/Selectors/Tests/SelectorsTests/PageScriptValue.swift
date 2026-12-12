import DOM

/// A value while a page script runs.
indirect enum PageScriptValue {
  case undefined
  case null
  case boolean(Bool)
  case number(Double)
  case string(String)
  case array([PageScriptValue])
  /// An element or the document.
  case node(NodeID)
  /// A plain object: an element's `dataset`, or a namespace like `Array`.
  case object([String: PageScriptValue])
  case function(PageScriptFunction)

  /// JavaScript's `===`. Arrays, objects, and functions are never equal,
  /// since each evaluation makes a new one here.
  func isStrictlyEqual(to other: Self) -> Bool {
    switch (self, other) {
    case (.undefined, .undefined), (.null, .null): true
    case (.boolean(let left), .boolean(let right)): left == right
    case (.number(let left), .number(let right)): left == right
    case (.string(let left), .string(let right)): left == right
    case (.node(let left), .node(let right)): left == right
    default: false
    }
  }

  /// JavaScript's `==`, for the operands these scripts compare: `null`
  /// and `undefined` are equal to each other, and otherwise as `===`.
  func isLooselyEqual(to other: Self) -> Bool {
    switch (self, other) {
    case (.undefined, .null), (.null, .undefined): true
    default: isStrictlyEqual(to: other)
    }
  }

  var isTruthy: Bool {
    switch self {
    case .undefined, .null: false
    case .boolean(let value): value
    case .number(let value): value != 0 && !value.isNaN
    case .string(let text): !text.isEmpty
    case .array, .node, .object, .function: true
    }
  }

  var typeName: String {
    switch self {
    case .undefined: "undefined"
    case .null, .array, .node, .object: "object"
    case .boolean: "boolean"
    case .number: "number"
    case .string: "string"
    case .function: "function"
    }
  }

  /// The value as `String()` would write it, for the values these scripts
  /// join into names.
  var text: String {
    switch self {
    case .undefined: "undefined"
    case .null: "null"
    case .boolean(let value): String(value)
    case .number(let value):
      if value == value.rounded() && abs(value) < 1e15 { String(Int(value)) } else { String(value) }
    case .string(let text): text
    case .array(let elements): elements.map(\.text).joined(separator: ",")
    case .node: "[object Element]"
    case .object: "[object Object]"
    case .function: "function"
    }
  }
}

/// A function a script can call: one it declared, with the scope it was
/// declared in, or one built in, with the value it was read from.
indirect enum PageScriptFunction {
  case closure(parameters: [String], body: [PageScriptStatement], scope: PageScriptScope)
  case builtIn(String, receiver: PageScriptValue?)
}

/// The variables of one scope, and the scope around it.
final class PageScriptScope {
  private var variables: [String: PageScriptValue] = [:]
  let parent: PageScriptScope?

  init(parent: PageScriptScope?) {
    self.parent = parent
  }

  func lookUp(_ name: String) -> PageScriptValue? {
    variables[name] ?? parent?.lookUp(name)
  }

  func declare(_ name: String, _ value: PageScriptValue) {
    variables[name] = value
  }

  /// Sets the variable in the nearest scope that has it, and returns
  /// whether there was one.
  func assign(_ name: String, _ value: PageScriptValue) -> Bool {
    if variables[name] != nil {
      variables[name] = value
      return true
    }
    return parent?.assign(name, value) ?? false
  }
}

/// Why running a script stopped.
enum PageScriptError: Error {
  /// A `throw` or an exception from a built-in, which `catch` catches.
  case thrown(PageScriptValue)
  /// An assertion that failed.
  case assertion(String)
  /// Something this interpreter cannot run. `catch` does not catch it, so
  /// that a test never passes by skipping what it was meant to check.
  case unsupported(String)
}
