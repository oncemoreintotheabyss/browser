/// The binary properties of strings (Table 67), from the generated `emoji-sequences.txt`.
struct EmojiSequences: Sendable {
  /// Each property's characters and strings, by name.
  private let properties: [String: CharSet]

  static let shared = EmojiSequences(records: UnicodeDataResource.records(named: "emoji-sequences"))

  /// Reads lines of the form `Basic_Emoji 231A..231B` (a range of characters) or
  /// `RGI_Emoji_Flag_Sequence 1F1E6 1F1E8` (one sequence). RGI_Emoji is all of them (UTS #51).
  init(records: [[Substring]]) {
    var ranges: [String: [ClosedRange<UInt32>]] = [:]
    var strings: [String: Set<[UInt32]>] = [:]
    for record in records where record.count >= 2 {
      let name = String(record[0])
      let values = record.dropFirst().flatMap { $0.split(separator: ".") }.compactMap {
        UInt32($0, radix: 16)
      }
      guard let first = values.first, let last = values.last else { continue }
      if record.count == 2 {
        ranges[name, default: []].append(first...last)
      } else {
        strings[name, default: []].insert(values)
      }
    }
    var properties: [String: CharSet] = [:]
    for name in Set(ranges.keys).union(strings.keys) {
      properties[name] = CharSet(
        characters: CodePointSet(ranges[name] ?? []), strings: strings[name] ?? [])
    }
    properties["RGI_Emoji"] = CharSet(
      characters: CodePointSet(ranges.values.joined()), strings: Set(strings.values.joined()))
    self.properties = properties
  }

  /// The characters and strings of the property `name`.
  func elements(of name: String) -> CharSet {
    properties[name] ?? CharSet()
  }
}
