import Foundation
import StyleOutput
import Testing

/// Pins the JSON form of every property: `every-property.json` gives each one
/// a value that is not its initial value, and must decode to exactly the
/// style built here.
@Suite struct EveryPropertyTests {
  private func style() throws -> ComputedStyle {
    let tree = try Fixture.everyProperty.styledTree()
    return tree.style(of: try #require(tree.root))
  }

  /// The property names the encoded style has.
  private func encodedKeys(of style: ComputedStyle) throws -> Set<String> {
    let data = try JSONEncoder().encode(style)
    let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return Set(object.keys)
  }

  @Test func decodesGridProperties() throws {
    let style = try style()

    #expect(style.gridAutoColumns == [.breadth(.flex(1))])
    #expect(style.gridAutoFlow == .columnDense)
    #expect(style.gridAutoRows == [.breadth(.minContent), .breadth(.length(.length(pixels: 20)))])
    #expect(style.gridColumnEnd == .span(2))
    #expect(style.gridColumnStart == .line(-1))
    #expect(style.gridRowEnd == .line(3))
    #expect(style.gridRowStart == .span(1))
    let columns: [GridTrackSize] = [
      .breadth(.length(.length(pixels: 100))), .breadth(.flex(2)),
      .minmax(minimum: .auto, maximum: .length(.percentage(percent: 30))),
    ]
    #expect(style.gridTemplateColumns.sizes(autoRepetitions: 0) == columns)
    let rows: [GridTrackSize] = [.fitContent(.length(pixels: 50)), .breadth(.maxContent)]
    #expect(style.gridTemplateRows.sizes(autoRepetitions: 0) == rows)
    #expect(style.justifyItems == .legacy(.right))
    #expect(style.justifySelf == ItemAlignment(.end, overflow: .safe))
  }

  @Test func decodesFlexProperties() throws {
    let style = try style()

    #expect(style.alignContent == ContentDistribution(.spaceBetween))
    #expect(style.alignItems == ItemAlignment(.center))
    #expect(style.alignSelf == ItemAlignment(.flowEnd, overflow: .unsafe))
    #expect(style.columnGap == .lengthPercentage(.length(pixels: 12)))
    #expect(style.flexBasis == .content)
    #expect(style.flexDirection == .columnReverse)
    #expect(style.flexGrow == 2)
    #expect(style.flexShrink == 0.5)
    #expect(style.flexWrap == .wrap)
    #expect(style.justifyContent == ContentDistribution(.spaceEvenly))
    #expect(style.order == -1)
    #expect(style.rowGap == .lengthPercentage(.percentage(percent: 5)))
  }

  @Test func decodesBoxProperties() throws {
    let style = try style()

    #expect(style.boxSizing == .borderBox)
    #expect(style.clear == .both)
    #expect(style.contain == Containment(inlineSize: true, paint: true))
    #expect(style.display == .flowRoot)
    #expect(style.float == .left)
    #expect(style.opacity == 0.5)
    #expect(style.overflowX == .hidden)
    #expect(style.overflowY == .scroll)
    #expect(style.position == .relative)
    #expect(style.scale == .factors(scaleX: 2, scaleY: 0.5, scaleZ: 1))
    #expect(
      style.transform == [
        .translate(horizontal: .length(pixels: 10), vertical: .percentage(percent: 50)),
        .rotate(degrees: 45),
        .scale(horizontal: 2, vertical: 1),
        .skew(horizontal: 10, vertical: 0),
        .matrix(TransformMatrix(m11: 1, m12: 0, m21: 0, m22: 1, m41: 5, m42: 6)),
      ])
    #expect(style.alignmentBaseline == .central)
    #expect(style.baselineShift == .length(.percentage(percent: 20)))
    #expect(style.baselineSource == .last)
    #expect(style.zIndex == .integer(3))
  }

  @Test func decodesSizeProperties() throws {
    let style = try style()

    #expect(style.bottom == .length(pixels: 7))
    #expect(style.height == .percentage(percent: 50))
    #expect(style.left == .percentage(percent: 10))
    #expect(style.maxHeight == .length(pixels: 600))
    #expect(style.maxWidth == .maxContent)
    #expect(style.minHeight == .minContent)
    #expect(style.minWidth == .length(pixels: 100))
    #expect(style.right == .lengthPercentage(.calculation(pixels: 9, percent: 0)))
    #expect(style.top == .length(pixels: -5))
    #expect(style.width == .fitContent)
  }

  @Test func decodesSpacingProperties() throws {
    let style = try style()

    #expect(style.marginBottom == .length(pixels: 12))
    #expect(style.marginLeft == .auto)
    #expect(style.marginRight == .percentage(percent: 5))
    #expect(style.marginTop == .length(pixels: -8))
    #expect(style.paddingBottom == .length(pixels: 4))
    #expect(style.paddingLeft == .percentage(percent: 2))
    #expect(style.paddingRight == .length(pixels: 6))
    #expect(style.paddingTop == .calculation(pixels: 8, percent: 1))
  }

  @Test func decodesBorderAndBackgroundProperties() throws {
    let style = try style()
    let gray = AbsoluteColor(red: 0.5, green: 0.5, blue: 0.5, alpha: 1)
    let background = AbsoluteColor(red: 1, green: 0.5, blue: 0.25, alpha: 0.75, isLegacy: false)

    #expect(style.backgroundColor == .absolute(background))
    #expect(style.borderBottomColor == .absolute(.init(red: 0, green: 0, blue: 1, alpha: 1)))
    #expect(style.borderBottomStyle == .dashed)
    #expect(style.borderBottomWidth == 3)
    #expect(style.borderLeftColor == .absolute(.init(red: 0, green: 1, blue: 0, alpha: 1)))
    #expect(style.borderLeftStyle == .dotted)
    #expect(style.borderLeftWidth == 4)
    #expect(style.borderRightColor == .absolute(.init(red: 1, green: 0, blue: 0, alpha: 1)))
    #expect(style.borderRightStyle == .double)
    #expect(style.borderRightWidth == 2)
    #expect(style.borderTopColor == .absolute(gray))
    #expect(style.borderTopStyle == .solid)
    #expect(style.borderTopWidth == 1)
  }

  @Test func decodesFontProperties() throws {
    let style = try style()

    #expect(style.fontFamily == [.named("Helvetica Neue"), .generic(.sansSerif)])
    #expect(style.fontSize == 20)
    #expect(style.fontStretch == 75)
    #expect(style.fontStyle == .oblique(degrees: 14))
    #expect(style.fontWeight == 700)
  }

  @Test func decodesTextProperties() throws {
    let style = try style()

    #expect(style.color == AbsoluteColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1))
    #expect(style.direction == .rightToLeft)
    #expect(style.dominantBaseline == .hanging)
    #expect(style.letterSpacing == 1.5)
    #expect(style.lineBreak == .strict)
    #expect(style.lineHeight == .number(1.5))
    #expect(style.listStylePosition == .inside)
    #expect(style.listStyleType == .string("→ "))
    #expect(style.overflowWrap == .anywhere)
    #expect(style.tabSize == .number(4))
    #expect(style.textAlign == .justify)
    #expect(style.textWrapMode == .noWrap)
    #expect(style.visibility == .hidden)
    #expect(style.whiteSpaceCollapse == .preserve)
    #expect(style.wordBreak == .breakAll)
    #expect(style.wordSpacing == -2)
    #expect(style.writingMode == .verticalRightToLeft)
  }

  @Test func decodesShadows() throws {
    let style = try style()

    #expect(
      style.boxShadow == [
        Shadow(
          offsetX: 2, offsetY: 3, blur: 4, spread: 1,
          color: .absolute(AbsoluteColor(red: 0, green: 0, blue: 0, alpha: 0.5))),
        Shadow(offsetX: 0, offsetY: 0, isInset: true),
      ])
    #expect(style.textShadow == [Shadow(offsetX: 1, offsetY: 2, blur: 3)])
  }

  @Test func decodesBorderRadii() throws {
    let style = try style()

    #expect(style.borderTopLeftRadius == CornerRadius(.length(pixels: 8)))
    #expect(
      style.borderTopRightRadius
        == CornerRadius(horizontal: .length(pixels: 6), vertical: .length(pixels: 3)))
    #expect(style.borderBottomRightRadius == CornerRadius(.percentage(percent: 10)))
    #expect(
      style.borderBottomLeftRadius
        == CornerRadius(horizontal: .percentage(percent: 50), vertical: .length(pixels: 4)))
  }

  @Test func writesACircularCornerAsOneValue() throws {
    let json = String(
      decoding: try JSONEncoder().encode(CornerRadius(.length(pixels: 5))), as: UTF8.self)
    #expect(json == "5")
  }

  @Test func decodesFragmentationProperties() throws {
    let style = try style()

    #expect(style.orphans == 3)
    #expect(style.widows == 4)
  }

  @Test func decodesTimingProperties() throws {
    let style = try style()

    #expect(style.animationDelay == [0.25])
    #expect(style.animationDuration == [1, 3])
    #expect(style.transitionDelay == [-1, 0.5])
    #expect(style.transitionDuration == [2])
    #expect(style.animationTimingFunction == [.easeIn, .steps(4, .jumpNone)])
    #expect(style.transitionTimingFunction == [.cubicBezier([0.1, 0.7, 1, 0.1])])
  }

  @Test func decodesTextDecorationProperties() throws {
    let style = try style()

    #expect(
      style.textDecorationColor == .absolute(AbsoluteColor(red: 0, green: 0, blue: 1, alpha: 1)))
    #expect(style.textDecorationLine == TextDecorationLine(underline: true, lineThrough: true))
    #expect(style.textDecorationStyle == .wavy)
    #expect(style.textDecorationThickness == .length(2))
    #expect(style.textUnderlineOffset == .length(3))
  }

  @Test(arguments: [
    (#""none""#, TextDecorationLine.none),
    (#"["overline"]"#, TextDecorationLine(overline: true)),
    (
      #"["underline", "overline", "line-through", "blink"]"#,
      TextDecorationLine(underline: true, overline: true, lineThrough: true, blink: true)
    ),
  ])
  func readsDecorationLines(json: String, expected: TextDecorationLine) throws {
    let line = try JSONDecoder().decode(TextDecorationLine.self, from: Data(json.utf8))
    #expect(line == expected)
    let again = try JSONDecoder().decode(
      TextDecorationLine.self, from: try JSONEncoder().encode(line))
    #expect(again == expected)
  }

  @Test(arguments: [#"[]"#, #"["underline", "underline"]"#, #"["sideways"]"#, #""underline""#])
  func refusesDecorationLinesThatAreNotOne(json: String) {
    #expect(throws: DecodingError.self) {
      try JSONDecoder().decode(TextDecorationLine.self, from: Data(json.utf8))
    }
  }

  @Test func readsDecorationThicknessKeywords() throws {
    let fromFont = try JSONDecoder().decode(
      TextDecorationThickness.self, from: Data(#""from-font""#.utf8))
    let auto = try JSONDecoder().decode(TextDecorationThickness.self, from: Data(#""auto""#.utf8))

    #expect(fromFont == .fromFont)
    #expect(auto == .auto)
  }

  @Test func decodesBackgroundLayers() throws {
    let style = try style()

    #expect(style.backgroundAttachment == [.fixed, .local])
    #expect(style.backgroundClip == [.paddingBox, .borderAreaText])
    #expect(
      style.backgroundImage == [
        .url(ImageReference(url: "dots.png", baseURL: "https://example.test/style.css")), .none,
      ])
    #expect(style.backgroundOrigin == [.borderBox])
    #expect(style.backgroundPositionX == [.percentage(percent: 50)])
    #expect(
      style.backgroundPositionY == [.calculation(pixels: -10, percent: 100), .length(pixels: 4)])
    #expect(
      style.backgroundRepeat == [
        BackgroundRepeat(horizontal: .repeat, vertical: .noRepeat),
        BackgroundRepeat(horizontal: .space, vertical: .round),
      ])
    #expect(
      style.backgroundSize == [
        .cover, .explicit(width: .auto, height: .lengthPercentage(.percentage(percent: 25))),
      ])
  }

  @Test func coversEveryProperty() throws {
    let keys = try encodedKeys(of: try style())

    #expect(keys == Set(StyleProperty.allCases.map(\.rawValue)))
  }

  @Test func initialStyleEncodesAsAnEmptyObject() throws {
    #expect(try encodedKeys(of: ComputedStyle()).isEmpty)
  }

  @Test func inheritingTakesExactlyTheInheritedProperties() throws {
    let child = ComputedStyle(inheritingFrom: try style())
    let inherited = StyleProperty.allCases.filter(\.isInherited).map(\.rawValue)

    #expect(try encodedKeys(of: child) == Set(inherited))
  }
}
