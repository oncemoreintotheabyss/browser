/// Script_Extensions, from the generated `script-extensions.txt`. A character not listed there has
/// its Script as its only extension (UAX #24).
struct ScriptExtensions: Sendable {
  /// Each listed range and the short names of its scripts.
  private let entries: [(range: ClosedRange<UInt32>, scripts: Set<Substring>)]

  /// Every listed character.
  private let listed: CodePointSet

  static let shared = ScriptExtensions(
    records: UnicodeDataResource.records(named: "script-extensions"))

  /// Reads lines of the form `0951 0954 Beng Deva`.
  init(records: [[Substring]]) {
    entries = records.compactMap { record in
      guard record.count >= 3, let first = UInt32(record[0], radix: 16),
        let last = UInt32(record[1], radix: 16)
      else { return nil }
      return (first...last, Set(record.dropFirst(2)))
    }
    listed = CodePointSet(entries.map(\.range))
  }

  /// The characters whose Script_Extensions include the script with this canonical name.
  func characters(ofScript name: String) -> CodePointSet {
    let shortName = PropertyValueAliases.shared.shortScriptNames[name] ?? name
    let extended = entries.filter { $0.scripts.contains(Substring(shortName)) }.map(\.range)
    return ICUProperties.script(name).subtracting(listed).union(CodePointSet(extended))
  }
}
