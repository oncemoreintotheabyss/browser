extension Sequence<String> {
  /// The names in order, each once, as one line of text, or nil when there are none.
  var joinedWithoutRepeats: String? {
    var names: [String] = []
    for name in self where !names.contains(name) { names.append(name) }
    return names.isEmpty ? nil : names.joined(separator: ", ")
  }
}
