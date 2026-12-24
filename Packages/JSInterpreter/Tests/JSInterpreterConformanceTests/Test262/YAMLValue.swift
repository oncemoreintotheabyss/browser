/// A value in the subset of YAML that test262 front matter uses.
enum YAMLValue: Equatable, Sendable {
  case mapping([String: YAMLValue])
  case scalar(String)
  case sequence([YAMLValue])

  /// The value for `key`, if this is a mapping that has it.
  subscript(key: String) -> YAMLValue? {
    if case .mapping(let entries) = self { entries[key] } else { nil }
  }

  /// The text, if this is a scalar.
  var string: String? {
    if case .scalar(let text) = self { text } else { nil }
  }

  /// The scalars of a sequence. A lone scalar counts as a sequence of one.
  var strings: [String] {
    switch self {
    case .mapping: []
    case .scalar(let text): text.isEmpty ? [] : [text]
    case .sequence(let items): items.compactMap(\.string)
    }
  }
}
