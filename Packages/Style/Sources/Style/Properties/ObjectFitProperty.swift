import StyleOutput

/// `object-fit: fill | none | [contain | cover] || scale-down` (CSS Images 4,
/// section 5.1), as its computed value writes it: `contain scale-down` is
/// `scale-down`, since a `scale-down` alone is "Equivalent to contain
/// scale-down".
enum ObjectFitProperty {
  static let definition = PropertyDefinition.longhand(.objectFit, parse)

  static func parse(_ cursor: inout ValueCursor) -> SpecifiedValue? {
    var keywords: [String] = []
    while keywords.count < 2, let keyword = cursor.nextKeyword {
      _ = cursor.consume()
      keywords.append(keyword)
    }
    let fit: ObjectFit? =
      switch Set(keywords) {
      case ["contain", "scale-down"]: .scaleDown
      case ["cover", "scale-down"]: .coverScaleDown
      default: keywords.count == 1 ? ObjectFit(rawValue: keywords[0]) : nil
      }
    return fit.map { .keyword($0.rawValue) }
  }
}
