import CSSParser
import Infra

extension StylesheetReader {
  /// `@keyframes <keyframes-name> { <qualified-rule-list> }`: CSS
  /// Animations 1, section 3. A rule whose name is invalid is dropped, and
  /// so is a keyframe rule whose selector is. Inside a style rule it is
  /// dropped too (CSS Nesting 1 allows only conditional rules there);
  /// inside `@scope` it is kept, unscoped, as every name-defining rule is
  /// (CSS Cascading and Inheritance 6, section 2.5.3).
  mutating func readKeyframes(_ rule: CSSAtRule, children: [CSSRule], in context: Context) {
    guard context.parentSelectors == nil || context.isScopeBody,
      let name = Self.keyframesName(rule.prelude)
    else { return }
    var keyframes: [Keyframe] = []
    for child in children {
      guard case .qualifiedRule(let keyframe) = child,
        let offsets = Self.keyframeOffsets(keyframe.prelude)
      else { continue }
      let declarations = keyframe.declarations.filter { !$0.isImportant }.flatMap {
        DeclarationParser.parse($0)
      }
      keyframes.append(
        Keyframe(offsets: offsets, declarations: declarations.filter { !Self.isAnimation($0) }))
    }
    let keyframesRule = KeyframesRule(
      name: name, keyframes: keyframes, layer: context.layer, conditions: context.conditions)
    appendKeyframes(keyframesRule)
  }

  /// `<keyframes-name> = <custom-ident> | <string>`, where the identifier is
  /// neither `none` nor a CSS-wide keyword (section 3).
  static func keyframesName(_ prelude: [CSSComponentValue]) -> String? {
    var cursor = ValueCursor(prelude)
    let name: String
    switch cursor.consume()?.tokenKind {
    case .identifier(let identifier):
      let lowercased = identifier.asciiLowercased()
      let isReserved = lowercased == "none" || lowercased == "default"
      guard !isReserved, CSSWideKeyword(rawValue: lowercased) == nil else { return nil }
      name = identifier
    case .string(let string):
      name = string
    default:
      return nil
    }
    return cursor.isAtEnd ? name : nil
  }

  /// `<keyframe-selector> = from | to | <percentage [0,100]>`, a list of
  /// them separated by commas (section 3.1), as offsets from 0 to 1.
  static func keyframeOffsets(_ prelude: [CSSComponentValue]) -> [Double]? {
    var offsets: [Double] = []
    for entry in prelude.split(separator: .comma, omittingEmptySubsequences: false) {
      var cursor = ValueCursor(Array(entry))
      let offset: Double
      switch cursor.consume()?.tokenKind {
      case .identifier(let name) where name.asciiLowercased() == "from": offset = 0
      case .identifier(let name) where name.asciiLowercased() == "to": offset = 1
      case .percentage(let number) where (0...100).contains(number.value):
        offset = number.value / 100
      default: return nil
      }
      guard cursor.isAtEnd else { return nil }
      offsets.append(offset)
    }
    return offsets.isEmpty ? nil : offsets
  }

  /// Whether a declaration sets an animation property, which a keyframe
  /// ignores (section 3.1).
  private static func isAnimation(_ declaration: PropertyDeclaration) -> Bool {
    declaration.property.name.hasPrefix("animation-")
  }
}
