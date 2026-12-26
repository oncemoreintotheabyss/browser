import CSSParser
import Infra

/// The box alignment properties, already valid, as CSSOM writes their specified values: the
/// keywords as written, in lowercase, but `first baseline` as `baseline` and `legacy` before
/// its position, their shortest forms, as browsers write them. The parsed values lose what is
/// written: `flex-start` is `flow-start` once computed.
enum AlignmentSpecifiedSerialization {
  /// The values of the longhands a declaration of `name` sets, in order, from its components
  /// without white space; nil for a property that is not an alignment property or a place
  /// shorthand.
  static func longhandValues(of name: String, _ components: [CSSComponentValue]) -> [String]? {
    if let pair = ShorthandLonghandNames.pair(of: name), name.hasPrefix("place-") {
      return place(components, align: pair[0], justify: pair[1])
    }
    guard longhands.contains(name) else { return nil }
    return value(components[...]).map { [$0] }
  }

  private static let longhands: Set<String> = [
    "align-content", "align-items", "align-self", "justify-content", "justify-items",
    "justify-self",
  ]

  /// The align longhand's value, then the justify longhand's: the components split where both
  /// parts are valid, the first part taken for both when it is the whole.
  private static func place(_ components: [CSSComponentValue], align: String, justify: String)
    -> [String]?
  {
    for split in 1...components.count {
      let alignPart = components[..<split]
      let justifyPart = split == components.count ? alignPart : components[split...]
      guard parses(alignPart, as: align), parses(justifyPart, as: justify) else { continue }
      guard let alignValue = value(alignPart), let justifyValue = value(justifyPart) else {
        return nil
      }
      return [alignValue, justifyValue]
    }
    // A single `<baseline-position>` sets `justify-content` to `start`.
    guard parses(components[...], as: align), let alignValue = value(components[...]),
      alignValue.hasSuffix("baseline")
    else { return nil }
    return [alignValue, "start"]
  }

  private static func parses(_ components: ArraySlice<CSSComponentValue>, as name: String) -> Bool {
    guard let definition = PropertyRegistry.definition(named: name) else { return false }
    return DeclarationParser.parseValue(Array(components), as: definition) != nil
  }

  private static func value(_ components: ArraySlice<CSSComponentValue>) -> String? {
    var keywords: [String] = []
    for component in components {
      guard case .identifier(let keyword) = component.tokenKind else { return nil }
      keywords.append(keyword.asciiLowercased())
    }
    if keywords == ["first", "baseline"] { return "baseline" }
    if keywords.count == 2, let index = keywords.firstIndex(of: "legacy") {
      return "legacy \(keywords[1 - index])"
    }
    return keywords.joined(separator: " ")
  }
}
