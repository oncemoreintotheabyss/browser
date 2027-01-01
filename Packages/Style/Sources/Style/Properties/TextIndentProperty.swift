import CSSParser
import Infra
import StyleOutput

/// `text-indent`: `[ <length-percentage> ] && hanging? && each-line?`
/// ([CSS Text 3, section 8.1](https://drafts.csswg.org/css-text-3/#text-indent-property)).
/// The value is a list: the amount, then the keywords in that order.
enum TextIndentProperty {
  private static let keywords = ["hanging", "each-line"]

  static let definition = PropertyDefinition.longhand(.textIndent) { cursor in
    var amount: SpecifiedValue?
    var found: Set<String> = []
    while !cursor.isAtEnd {
      if let keyword = keywords.first(where: { cursor.consumeKeyword($0) }) {
        guard found.insert(keyword).inserted else { return nil }
      } else if amount == nil, let value = ValueGrammar.lengthPercentage(&cursor) {
        amount = value
      } else {
        return nil
      }
    }
    guard let amount else { return nil }
    return .list([amount] + keywords.filter(found.contains).map(SpecifiedValue.keyword))
  }

  /// A valid value's components as CSSOM writes them: in the grammar's order.
  static func specifiedValue(of components: [CSSComponentValue]) -> String? {
    guard let amount = components.first(where: SpecifiedComponent.isLength),
      let length = SpecifiedComponent.length(amount)
    else { return nil }
    let written = components.compactMap { component -> String? in
      guard case .identifier(let name) = component.tokenKind else { return nil }
      return name.asciiLowercased()
    }
    return ([length] + keywords.filter(written.contains)).joined(separator: " ")
  }

  /// A specified value's amount and keywords.
  static func parts(of value: SpecifiedValue) -> (amount: SpecifiedLength, keywords: [String])? {
    guard case .list(let values) = value, case .length(let amount) = values.first else {
      return nil
    }
    return (
      amount,
      values.dropFirst().compactMap { if case .keyword(let keyword) = $0 { keyword } else { nil } }
    )
  }
}
