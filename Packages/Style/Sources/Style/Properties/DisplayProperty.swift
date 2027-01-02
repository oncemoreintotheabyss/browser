import StyleOutput

/// `display`: CSS Display 3, section 2, with `ruby`, the ruby internal types, and `run-in`,
/// which Layout does not lay out as such yet.
enum DisplayProperty {
  static let definition = PropertyDefinition.longhand(.display) { cursor in
    parse(&cursor).map(SpecifiedValue.display)
  }

  static func parse(_ cursor: inout ValueCursor) -> Display? {
    guard let first = cursor.consumeKeyword() else { return nil }
    if let single = singleKeyword(first) { return single }
    var keywords = [first]
    while let keyword = cursor.attempt({ $0.consumeKeyword() }) {
      keywords.append(keyword)
    }
    return multipleKeywords(keywords)
  }

  /// `<display-internal>`, `<display-box>`, and `<display-legacy>`, which
  /// stand alone, and the `-webkit-` keywords of the Compatibility Standard.
  private static func singleKeyword(_ keyword: String) -> Display? {
    switch keyword {
    case "-webkit-box": .box(outside: .block, inside: .webkitBox, isListItem: false)
    case "-webkit-flex": .box(outside: .block, inside: .flex, isListItem: false)
    case "-webkit-inline-box": .box(outside: .inline, inside: .webkitBox, isListItem: false)
    case "-webkit-inline-flex": .box(outside: .inline, inside: .flex, isListItem: false)
    case "contents": .contents
    case "inline-block": .inlineBlock
    case "inline-flex": .box(outside: .inline, inside: .flex, isListItem: false)
    case "inline-grid": .box(outside: .inline, inside: .grid, isListItem: false)
    case "inline-table": .box(outside: .inline, inside: .table, isListItem: false)
    case "none": Display.none
    default: DisplayInternal(rawValue: keyword).map(Display.layoutInternal)
    }
  }

  /// `[ <display-outside> || <display-inside> ] | <display-listitem>`. An
  /// omitted outside type is `block`, or `inline` for `ruby`, and an omitted
  /// inside type `flow` (section 2.1 and 2.2).
  private static func multipleKeywords(_ keywords: [String]) -> Display? {
    var outside: DisplayOutside?
    var inside: DisplayInside?
    var isListItem = false
    for keyword in keywords {
      if keyword == "list-item", !isListItem {
        isListItem = true
      } else if let value = DisplayOutside(rawValue: keyword), outside == nil {
        outside = value
      } else if let value = DisplayInside(rawValue: keyword), value != .webkitBox, inside == nil {
        inside = value
      } else {
        return nil
      }
    }
    let resolvedInside = inside ?? .flow
    if isListItem, resolvedInside != .flow, resolvedInside != .flowRoot { return nil }
    let defaultOutside: DisplayOutside = resolvedInside == .ruby ? .inline : .block
    return .box(
      outside: outside ?? defaultOutside, inside: resolvedInside, isListItem: isListItem)
  }
}
