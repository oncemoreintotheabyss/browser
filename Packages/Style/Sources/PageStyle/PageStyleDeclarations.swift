import CSSParser
import Foundation
import ScriptEngineInterface
import Style

/// `element.style` and `CSS.supports()` for a page's scripts, ScriptEngineInterface's
/// `StyleDeclarationParsing` answered by Style's `DeclarationParser`.
///
/// Style has no serializer of most specified values, so a declaration's value is kept as it
/// was written, trimmed, unless it is one math function, a `transform`, or a font property
/// `FontSpecifiedSerialization` writes: `getPropertyValue()`
/// gives what a script set, which is right only where that is already the canonical
/// serialization. A longhand set by a shorthand keeps the
/// shorthand's text, and the block serializes it back as the shorthand while all of its
/// longhands still have it, so that the `style` attribute keeps what was set.
public final class PageStyleDeclarations: StyleDeclarationParsing {
  /// The shorthand each longhand and value came from, as parsed so far.
  private var shorthands: [Key: String] = [:]

  private struct Key: Hashable {
    var property: String
    var value: String
  }

  public init() {}

  public func declarations(in text: String) -> [StyleDeclaration] {
    var parser = CSSSyntaxParser(text)
    var result: [StyleDeclaration] = []
    for declaration in parser.parseDeclarationList() {
      let value = Self.valueText(of: declaration, in: text)
      for parsed in parse(declaration, value: value) {
        // A later declaration of a property replaces an earlier one, unless only the earlier
        // one is important, as the cascade would order them.
        let keepsEarlier = result.contains {
          $0.property == parsed.property && $0.isImportant && !parsed.isImportant
        }
        if keepsEarlier { continue }
        result.removeAll { $0.property == parsed.property }
        result.append(parsed)
      }
    }
    return result
  }

  public func declarations(setting property: String, to value: String) -> [StyleDeclaration]? {
    let text = "\(property): \(value)"
    var parser = CSSSyntaxParser(text)
    let parsed = parser.parseDeclarationList()
    guard parsed.count == 1, let declaration = parsed.first, !declaration.isImportant,
      Self.sameName(declaration.name, property)
    else { return nil }
    let declarations = parse(declaration, value: value.trimmingCharacters(in: .whitespaces))
    return declarations.isEmpty ? nil : declarations
  }

  public func longhands(of property: String) -> [String] {
    if property.hasPrefix("--") { return [property] }
    var parser = CSSSyntaxParser("\(property): initial")
    let parsed = parser.parseDeclarationList()
    guard parsed.count == 1, let declaration = parsed.first,
      Self.sameName(declaration.name, property)
    else { return [] }
    return DeclarationParser.parse(declaration).map(\.property.name)
  }

  public func value(of property: String, in declarations: [StyleDeclaration]) -> String {
    let longhands = longhands(of: property)
    let found = longhands.compactMap { longhand in
      declarations.first { $0.property == longhand }
    }
    guard found.count == longhands.count, let first = found.first,
      found.allSatisfy({ $0.isImportant == first.isImportant })
    else { return "" }
    let values = Dictionary(found.map { ($0.property, $0.value) }) { first, _ in first }
    guard found.allSatisfy({ $0.value == first.value }) else {
      return SpecifiedValueSerialization.shorthandValue(of: property, longhands: values) ?? ""
    }
    // Longhands that were serialized, not given the shorthand's text, may still write back as
    // something else (`border-radius: 1px 2px` on each corner is `1px / 2px`).
    if longhands.count > 1, shorthands[Self.key(first)] == nil,
      let shorthand = SpecifiedValueSerialization.shorthandValue(of: property, longhands: values)
    {
      return shorthand
    }
    if longhands.count == 1, !property.hasPrefix("--"),
      shorthands[Self.key(first)] != nil, !parses(first.property, first.value)
    {
      return ""
    }
    return first.value
  }

  public func serialize(_ declarations: [StyleDeclaration]) -> String {
    var written: Set<String> = []
    var items: [String] = []
    for declaration in declarations where !written.contains(declaration.property) {
      let priority = declaration.isImportant ? " !important" : ""
      let shorthand = writtenShorthand(of: declaration, in: declarations, besides: written)
      if let (name, value) = shorthand {
        written.formUnion(longhands(of: name))
        items.append("\(name): \(value)\(priority);")
        continue
      }
      let name = shorthandName(of: declaration, in: declarations) ?? declaration.property
      written.formUnion(longhands(of: name))
      items.append("\(name): \(declaration.value)\(priority);")
    }
    return items.joined(separator: " ")
  }

  /// The shorthands CSSOM's "serialize a CSS declaration block" writes a block's longhands back
  /// as, here, most longhands first: so far the grid templates.
  private static let writtenShorthands = ["grid", "grid-template"]

  /// The first of `writtenShorthands` that has `declaration` among its longhands, all of them in
  /// `declarations` with the same importance and none written yet, and that writes them as a
  /// value that is not empty, as CSSOM's "serialize a CSS declaration block" does. Nil for a
  /// longhand that keeps the text of the shorthand it came from.
  private func writtenShorthand(
    of declaration: StyleDeclaration, in declarations: [StyleDeclaration],
    besides written: Set<String>
  ) -> (name: String, value: String)? {
    guard shorthands[Self.key(declaration)] == nil else { return nil }
    for name in Self.writtenShorthands {
      let names = longhands(of: name)
      guard names.contains(declaration.property), written.isDisjoint(with: names) else { continue }
      let found = names.compactMap { longhand in declarations.first { $0.property == longhand } }
      guard found.count == names.count,
        found.allSatisfy({
          $0.isImportant == declaration.isImportant && shorthands[Self.key($0)] == nil
        })
      else { continue }
      let values = Dictionary(found.map { ($0.property, $0.value) }) { first, _ in first }
      if let value = SpecifiedValueSerialization.shorthandValue(of: name, longhands: values),
        !value.isEmpty
      {
        return (name, value)
      }
    }
    return nil
  }

  public func supports(property: String, value: String) -> Bool {
    declarations(setting: property, to: value) != nil
  }

  /// `CSS.supports(conditionText)`: the condition as an `@supports` rule's, or, failing
  /// that, inside parentheses, as CSS Conditional 4 allows a bare declaration.
  public func supports(condition: String) -> Bool {
    Self.ruleApplies(condition) || Self.ruleApplies("(\(condition))")
  }

  private static func ruleApplies(_ condition: String) -> Bool {
    let sheet = Stylesheet(parsing: "@supports \(condition) { a { color: red } }", origin: .author)
    return !sheet.items.isEmpty
  }

  /// The declarations `declaration` gives, its value as `value`, each remembered with the
  /// shorthand it came from.
  private func parse(_ declaration: CSSDeclaration, value authored: String) -> [StyleDeclaration] {
    let longhands = DeclarationParser.parse(declaration)
    let name = declaration.name.hasPrefix("--") ? declaration.name : declaration.name.lowercased()
    let serializedComponents = ComponentSpecifiedSerialization.longhandValues(
      of: name, value: declaration.value)
    if let serialized = serializedComponents
      ?? Self.serializedLonghands(
        longhands, of: declaration, name: name)
    {
      return zip(longhands, serialized).map {
        StyleDeclaration(
          property: $0.property.name, value: $1, isImportant: declaration.isImportant)
      }
    }
    // An empty custom property is written as one space, as `StyledDocument` writes it.
    let isEmptyCustomProperty = name.hasPrefix("--") && authored.isEmpty
    let value =
      Self.transformText(of: declaration) ?? Self.mathFunctionText(of: declaration)
      ?? (isEmptyCustomProperty ? " " : authored)
    let result = longhands.map {
      StyleDeclaration(
        property: $0.property.name, value: value, isImportant: declaration.isImportant)
    }
    if result.count > 1 || result.first?.property != name {
      for item in result { shorthands[Self.key(item)] = name }
    }
    return result
  }

  /// The shorthand to write `declaration` as: the one it came from, when it does not parse as
  /// its own longhand and every longhand of the shorthand still has its value.
  private func shorthandName(
    of declaration: StyleDeclaration, in declarations: [StyleDeclaration]
  ) -> String? {
    guard let name = shorthands[Self.key(declaration)],
      !parses(declaration.property, declaration.value)
    else { return nil }
    let complete = longhands(of: name).allSatisfy { longhand in
      declarations.contains {
        $0.property == longhand && $0.value == declaration.value
          && $0.isImportant == declaration.isImportant
      }
    }
    return complete ? name : nil
  }

  private func parses(_ property: String, _ value: String) -> Bool {
    declarations(setting: property, to: value) != nil
  }

  /// Each longhand's value as `SpecifiedValueSerialization` writes it, for a declaration it
  /// can write whole: a longhand of a single token (several tokens may hold what parsing
  /// drops, such as `safe`) or of a set of keywords or a `display`, which keep them all, or a shorthand
  /// `SpecifiedValueSerialization` writes, without functions. Nil otherwise.
  private static func serializedLonghands(
    _ longhands: [PropertyDeclaration], of declaration: CSSDeclaration, name: String
  ) -> [String]? {
    let components = declaration.value.filter { !$0.isWhitespace }
    guard !longhands.isEmpty, components.allSatisfy({ if case .token = $0 { true } else { false } })
    else { return nil }
    let isLonghand = longhands.count == 1 && longhands[0].property.name == name
    let isKeywordSet =
      switch longhands[0].value {
      case .specified(.display), .specified(.keywords): true
      default: false
      }
    let isSerializableShorthand = SpecifiedValueSerialization.writesShorthand(name)
    guard (isLonghand && (components.count == 1 || isKeywordSet)) || isSerializableShorthand
    else { return nil }
    let values = longhands.compactMap { SpecifiedValueSerialization.value(of: $0.value) }
    return values.count == longhands.count ? values : nil
  }

  private static func key(_ declaration: StyleDeclaration) -> Key {
    Key(property: declaration.property, value: declaration.value)
  }

  private static func sameName(_ parsed: String, _ property: String) -> Bool {
    property.hasPrefix("--") ? parsed == property : parsed.lowercased() == property.lowercased()
  }

  /// The specified value of a declaration whose value is one math function, as CSS Values 4
  /// serializes it; nil for any other value, which keeps its text as written.
  private static func mathFunctionText(of declaration: CSSDeclaration) -> String? {
    guard !declaration.name.hasPrefix("--") else { return nil }
    let components = declaration.value.filter { !$0.isWhitespace }
    guard components.count == 1 else { return nil }
    return MathFunctionSerialization.specifiedValue(of: components[0])
  }

  /// The specified value of a `transform` declaration, as `TransformListSerialization`
  /// writes it; nil for any other property.
  private static func transformText(of declaration: CSSDeclaration) -> String? {
    guard declaration.name.lowercased() == "transform" else { return nil }
    return TransformListSerialization.specifiedValue(of: declaration.value)
  }

  /// A declaration's value as written: its source after the colon, trimmed, without
  /// `!important`.
  private static func valueText(of declaration: CSSDeclaration, in text: String) -> String {
    if let original = declaration.originalText {
      return original.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    let bytes = Array(text.utf8)
    let range = declaration.sourceRange.clamped(to: 0..<bytes.count)
    let source = String(decoding: bytes[range], as: UTF8.self)
    guard let colon = source.firstIndex(of: ":") else { return "" }
    let afterColon = source[source.index(after: colon)...]
    var value = afterColon.trimmingCharacters(in: .whitespacesAndNewlines)
    if declaration.isImportant, let bang = value.lastIndex(of: "!") {
      value = value[..<bang].trimmingCharacters(in: .whitespacesAndNewlines)
    }
    return value
  }
}
