/// The spellings of General_Category and Script values that `\p{...}` accepts, from
/// `PropertyValueAliases.txt` (22.2.2.9.8 UnicodeMatchPropertyValue). Matching is exact: case,
/// spaces, hyphens, and underscores all count, and there is no `Is` prefix.
struct PropertyValueAliases: Sendable {
  /// Every spelling of a General_Category value, to its canonical (long) name.
  let generalCategory: [String: String]

  /// Every spelling of a Script value, to its canonical (long) name.
  let script: [String: String]

  /// Every canonical Script name, to its short name, the one `ScriptExtensions.txt` uses.
  let shortScriptNames: [String: String]

  static let shared = PropertyValueAliases(
    records: UnicodeDataResource.records(named: "property-value-aliases"))

  /// Reads lines of the form `gc Uppercase_Letter Lu`: the property, the canonical name, and the
  /// other names.
  init(records: [[Substring]]) {
    var generalCategory: [String: String] = [:]
    var script: [String: String] = [:]
    var shortScriptNames: [String: String] = [:]
    for record in records where record.count >= 2 {
      let canonical = String(record[1])
      for name in record.dropFirst() {
        if record[0] == "gc" {
          generalCategory[String(name)] = canonical
        } else {
          script[String(name)] = canonical
        }
      }
      if record[0] == "sc", record.count >= 3 {
        shortScriptNames[canonical] = String(record[2])
      }
    }
    self.generalCategory = generalCategory
    self.script = script
    self.shortScriptNames = shortScriptNames
  }
}
