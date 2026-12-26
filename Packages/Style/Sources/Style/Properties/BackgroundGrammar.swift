import CSSParser
import StyleOutput

/// The grammars of one background layer's values: CSS Backgrounds 3,
/// sections 2.3 to 2.9.
enum BackgroundGrammar {
  /// `<bg-image> = <image> | none`. A URL is kept as written; its
  /// stylesheet's URL is added once the stylesheet is read
  /// (`Stylesheet.relativeImages(to:)`). Gradients are `GradientGrammar`'s;
  /// `image()`, `image-set()`, and `cross-fade()` match, so the declaration
  /// is kept, but draw nothing yet.
  static func image(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    switch cursor.next {
    case .token(let token):
      switch token.kind {
      case .url(let url):
        _ = cursor.consume()
        return .image(.url(ImageReference(url: url)))
      case .identifier(let name) where name.lowercased() == "none":
        _ = cursor.consume()
        return .image(.none)
      default:
        return nil
      }
    case .function(let function):
      let name = function.name.lowercased()
      if name == "url" || name == "src" {
        guard case .string(let url) = ValueCursor(function.value).next?.tokenKind else {
          return nil
        }
        _ = cursor.consume()
        return .image(.url(ImageReference(url: url)))
      }
      if name.hasSuffix("gradient") {
        guard let gradient = GradientGrammar.gradient(function) else { return nil }
        _ = cursor.consume()
        return .gradient(gradient)
      }
      if name == "light-dark" {
        guard let chosen = lightDarkImage(function) else { return nil }
        _ = cursor.consume()
        return chosen
      }
      if name == "cross-fade" {
        guard isCrossFade(function) else { return nil }
      } else {
        guard name == "image" || name == "image-set" else { return nil }
      }
      _ = cursor.consume()
      return .image(.none)
    default:
      return nil
    }
  }

  /// `light-dark(<image> | none, <image> | none)` (CSS Color 5, section 7):
  /// the image the element's used color scheme picks; nil while the scheme
  /// is not known, so the declaration is parsed again when computed. A
  /// `none` stands for `image(transparent)`, which draws nothing, as
  /// `none` does.
  private static func lightDarkImage(_ function: CSSFunction) -> BackgroundLayerValue? {
    let chosen = ColorParser.lightDarkChoice(function) { argument in
      var cursor = ValueCursor([argument])
      return image(&cursor) != nil && cursor.isAtEnd
    }
    guard let chosen else { return nil }
    var cursor = ValueCursor([chosen])
    return image(&cursor)
  }

  /// `cross-fade( <cf-image># )`, `<cf-image> = [ <image> | <color> ] &&
  /// <percentage [0,100]>?` (CSS Images 4, section 2.6).
  private static func isCrossFade(_ function: CSSFunction) -> Bool {
    let arguments = function.value.filter { !$0.isWhitespace }
      .split { $0.tokenKind == .comma }
    guard !arguments.isEmpty else { return false }
    return arguments.allSatisfy { argument in
      var percentages = 0
      var images = 0
      for component in argument {
        if case .percentage(let value) = component.tokenKind, (0...100).contains(value.value) {
          percentages += 1
          continue
        }
        var cursor = ValueCursor([component])
        guard image(&cursor) != nil || cursor.consumeColor() != nil else { return false }
        images += 1
      }
      return images == 1 && percentages <= 1
    }
  }

  /// `<attachment> = scroll | fixed | local`.
  static func attachment(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    guard let keyword = cursor.nextKeyword, let attachment = BackgroundAttachment(rawValue: keyword)
    else { return nil }
    _ = cursor.consume()
    return .attachment(attachment)
  }

  /// One layer of `background-position-x`: `center | [ [ left | right |
  /// x-start | x-end ]? <length-percentage>? ]!` (CSS Backgrounds 4).
  static func positionX(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    axisOffset(&cursor, edges: ["left", "right", "x-start", "x-end"])
  }

  /// One layer of `background-position-y`: `background-position-x`'s
  /// grammar with `top`, `bottom`, `y-start`, and `y-end`.
  static func positionY(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    axisOffset(&cursor, edges: ["top", "bottom", "y-start", "y-end"])
  }

  /// `center`, or an edge keyword, an offset, or an edge keyword and then
  /// its offset. `edges` are the axis's near, far, start, and end keywords.
  private static func axisOffset(_ cursor: inout ValueCursor, edges: [String])
    -> BackgroundLayerValue?
  {
    if cursor.consumeKeyword("center") { return .offset(.center) }
    let index = cursor.nextKeyword.flatMap { edges.firstIndex(of: $0) }
    if index != nil { _ = cursor.consume() }
    var offset = PositionOffset.near
    offset.isFromFarEdge = index == 1 || index == 3
    offset.isLogical = index == 2 || index == 3
    if let length = cursor.consumeLength(allowsPercentage: true) {
      offset.offset = length
    } else if index == nil {
      return nil
    }
    return .offset(offset)
  }

  /// `<visual-box> = border-box | padding-box | content-box`.
  static func box(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    guard let keyword = cursor.nextKeyword, let box = BackgroundBox(rawValue: keyword) else {
      return nil
    }
    _ = cursor.consume()
    return .box(box)
  }

  /// `<bg-clip> = <visual-box> | border-area || text` (CSS Backgrounds 4).
  static func clip(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    if case .box(let box)? = cursor.attempt(Self.box) {
      return BackgroundClip(rawValue: box.rawValue).map { .clip($0) }
    }
    guard let first = clipShape(&cursor) else { return nil }
    let second = cursor.attempt { clipShape(&$0).flatMap { $0 == first ? nil : $0 } }
    return .clip(second == nil ? first : .borderAreaText)
  }

  /// `border-area` or `text`, alone.
  static func clipShape(_ cursor: inout ValueCursor) -> BackgroundClip? {
    if cursor.consumeKeyword("border-area") { return .borderArea }
    if cursor.consumeKeyword("text") { return .text }
    return nil
  }

  /// `<repeat-style> = repeat-x | repeat-y | <repetition>{1,2}`.
  static func repeatStyle(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    if cursor.consumeKeyword("repeat-x") {
      return .repeatStyle(BackgroundRepeat(horizontal: .repeat, vertical: .noRepeat))
    }
    if cursor.consumeKeyword("repeat-y") {
      return .repeatStyle(BackgroundRepeat(horizontal: .noRepeat, vertical: .repeat))
    }
    guard let first = repetition(&cursor) else { return nil }
    let second = repetition(&cursor) ?? first
    return .repeatStyle(BackgroundRepeat(horizontal: first, vertical: second))
  }

  private static func repetition(_ cursor: inout ValueCursor) -> BackgroundRepeat.Style? {
    guard let keyword = cursor.nextKeyword, let style = BackgroundRepeat.Style(rawValue: keyword)
    else { return nil }
    _ = cursor.consume()
    return style
  }

  /// `<bg-size> = [ <length-percentage [0,∞]> | auto ]{1,2} | cover |
  /// contain`. "If only one value is given the second is assumed to be
  /// auto."
  static func size(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    if cursor.consumeKeyword("cover") { return .size(.cover) }
    if cursor.consumeKeyword("contain") { return .size(.contain) }
    guard let width = sizeComponent(&cursor) else { return nil }
    let height: SpecifiedLength? = sizeComponent(&cursor) ?? nil
    return .size(.explicit(width: width, height: height))
  }

  /// A length, or `.some(nil)` for `auto`, or nil when neither is next.
  private static func sizeComponent(_ cursor: inout ValueCursor) -> SpecifiedLength?? {
    if cursor.consumeKeyword("auto") { return .some(nil) }
    guard let length = cursor.consumeLength(allowsPercentage: true, range: .nonNegative) else {
      return nil
    }
    return .some(length)
  }

  /// `<bg-position>`, CSS Backgrounds 3, section 2.6.
  /// The longest run of up to four parts that is a position wins, since a
  /// position may be followed by other values of the layer.
  static func position(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    position(&cursor, partCounts: [4, 3, 2, 1])
  }

  /// `<position>` (CSS Values 4, section 9.1), which a gradient's `at` takes: a
  /// `<bg-position>` without the three-part form.
  static func gradientPosition(_ cursor: inout ValueCursor) -> BackgroundLayerValue? {
    position(&cursor, partCounts: [4, 2, 1])
  }

  private static func position(_ cursor: inout ValueCursor, partCounts: [Int])
    -> BackgroundLayerValue?
  {
    for count in partCounts {
      var trial = cursor
      var parts: [PositionPart] = []
      while parts.count < count, let part = trial.attempt(PositionPart.parse) {
        parts.append(part)
      }
      guard parts.count == count, let axes = PositionPart.axes(of: parts) else { continue }
      cursor = trial
      return .position(horizontal: axes.horizontal, vertical: axes.vertical)
    }
    return nil
  }
}
