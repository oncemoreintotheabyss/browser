/// Where a built-in is, as a clause title of ECMA-262 or ECMA-402 names it: an optional `get` or
/// `set`, a root (a global's name, an intrinsic such as `%TypedArray%`, or a placeholder such as
/// `_NativeError_`), and property keys, each `.name` or ` [ %Symbol.name% ]`, then the
/// parameters, which are dropped. A title of any other shape, such as an abstract operation's or a
/// section's, is not a path.
struct BuiltinPath: Equatable {
  enum Accessor: String {
    case get
    case set
  }

  var accessor: Accessor?
  /// A global's name, an intrinsic with its percent signs, or a placeholder without its
  /// underscores (`NativeError`, `TypedArray`).
  var root: String
  /// Property keys, a symbol's written `%Symbol.iterator%`.
  var keys: [String]

  init(accessor: Accessor?, root: String, keys: [String]) {
    self.accessor = accessor
    self.root = root
    self.keys = keys
  }

  init?(title: String) {
    var text = Substring(title)
    if let parameters = text.range(of: " (") {
      text = text[..<parameters.lowerBound]
    }
    var accessor: Accessor?
    for candidate in [Accessor.get, .set] where text.hasPrefix(candidate.rawValue + " ") {
      accessor = candidate
      text = text.dropFirst(4)
    }
    var scanner = BuiltinPathScanner(text: text)
    guard let root = scanner.root() else { return nil }
    var keys: [String] = []
    while !scanner.isAtEnd {
      guard let key = scanner.key() else { return nil }
      keys.append(key)
    }
    self.init(accessor: accessor, root: root, keys: keys)
  }

  /// The path as the specification writes it, without parameters: what a gap list names.
  var id: String {
    var text = accessor.map { $0.rawValue + " " } ?? ""
    text += root
    for key in keys {
      text += key.hasPrefix("%") ? " [ \(key) ]" : ".\(key)"
    }
    return text
  }
}

/// Reads a `BuiltinPath`'s root and keys from the front of a title.
private struct BuiltinPathScanner {
  var text: Substring

  var isAtEnd: Bool { text.isEmpty }

  mutating func root() -> String? {
    if text.first == "%" {
      return intrinsic()
    }
    guard let name = identifier() else { return nil }
    let isPlaceholder = name.count > 2 && name.hasPrefix("_") && name.hasSuffix("_")
    return isPlaceholder ? String(name.dropFirst().dropLast()) : name
  }

  mutating func key() -> String? {
    if text.hasPrefix(".") {
      text = text.dropFirst()
      return identifier()
    }
    guard text.hasPrefix(" [ ") else { return nil }
    text = text.dropFirst(3)
    guard let symbol = intrinsic(), text.hasPrefix(" ]") else { return nil }
    text = text.dropFirst(2)
    return symbol
  }

  /// `%Name%` or `%Symbol.name%`, percent signs included.
  private mutating func intrinsic() -> String? {
    guard text.first == "%" else { return nil }
    let name = text.dropFirst().prefix { $0.isLetter || $0.isNumber || $0 == "." || $0 == "_" }
    let end = text.index(text.startIndex, offsetBy: name.count + 1)
    guard !name.isEmpty, end < text.endIndex, text[end] == "%" else { return nil }
    text = text[text.index(after: end)...]
    return "%\(name)%"
  }

  private mutating func identifier() -> String? {
    let name = text.prefix { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "$") }
    guard let first = name.first, !first.isNumber else { return nil }
    text = text.dropFirst(name.count)
    return String(name)
  }
}
