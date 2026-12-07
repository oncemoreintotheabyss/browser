import DisplayList
import Raster
import Testing

/// Border styles on square boxes with whole-pixel widths are exact.
@Suite struct BorderStyleTests {
  /// Red at two thirds of its brightness: the dark shade of the 3D styles.
  static let darkRed = Pixel(red: 170, green: 0, blue: 0)

  /// A 20 by 20 box whose four sides are red, in one style and width.
  static func bitmap(style: BorderStyle, width: Double) throws -> Bitmap {
    let outline = RoundedRectangle(rectangle: Rectangle(left: 0, top: 0, width: 20, height: 20))
    let edge = BorderEdge(width: width, color: .red, style: style)
    return try render(
      [.drawBorder(border: Border(outline: outline, edge: edge))], width: 20, height: 20)
  }

  @Test func doubleIsTwoLinesWithGapBetween() throws {
    let bitmap = try Self.bitmap(style: .double, width: 6)

    // Down the middle of the top side: two rows of line, two of gap, two
    // of line, then the inside of the box.
    #expect(bitmap.isFilled(with: .red, columns: 8..<12, rows: 0..<2))
    #expect(bitmap.isFilled(with: .clear, columns: 8..<12, rows: 2..<4))
    #expect(bitmap.isFilled(with: .red, columns: 8..<12, rows: 4..<6))
    #expect(bitmap.isFilled(with: .clear, columns: 8..<12, rows: 6..<14))
    // The outer line is a 20 by 20 frame and the inner one a 12 by 12 frame.
    #expect(bitmap.count(of: .red) == (400 - 256) + (144 - 64))
  }

  @Test func doubleTooThinForGapIsSolid() throws {
    let bitmap = try Self.bitmap(style: .double, width: 2)

    #expect(bitmap.count(of: .red) == 400 - 256)
  }

  @Test func insetDarkensTopAndLeft() throws {
    let bitmap = try Self.bitmap(style: .inset, width: 4)

    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 0..<4))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 0..<4, rows: 6..<14))
    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 16..<20))
    #expect(bitmap.isFilled(with: .red, columns: 16..<20, rows: 6..<14))
  }

  @Test func outsetDarkensBottomAndRight() throws {
    let bitmap = try Self.bitmap(style: .outset, width: 4)

    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 0..<4))
    #expect(bitmap.isFilled(with: .red, columns: 0..<4, rows: 6..<14))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 16..<20))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 16..<20, rows: 6..<14))
  }

  @Test func grooveIsInsetOutsideAndOutsetInside() throws {
    let bitmap = try Self.bitmap(style: .groove, width: 4)

    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 0..<2))
    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 2..<4))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 16..<18))
    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 18..<20))
  }

  @Test func ridgeIsOutsetOutsideAndInsetInside() throws {
    let bitmap = try Self.bitmap(style: .ridge, width: 4)

    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 0..<2))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 2..<4))
    #expect(bitmap.isFilled(with: .red, columns: 6..<14, rows: 16..<18))
    #expect(bitmap.isFilled(with: Self.darkRed, columns: 6..<14, rows: 18..<20))
  }

  /// A 40 by 40 box whose top side alone is drawn, 2 pixels wide.
  static func topSide(style: BorderStyle) throws -> Bitmap {
    let outline = RoundedRectangle(rectangle: Rectangle(left: 0, top: 0, width: 40, height: 40))
    let border = Border(
      outline: outline,
      top: BorderEdge(width: 2, color: .red, style: style),
      right: .none,
      bottom: .none,
      left: .none
    )
    return try render([.drawBorder(border: border)], width: 40, height: 40)
  }

  /// Dashes are three times the width, a whole dash at each end, the gaps
  /// stretched to fit: on a 40 pixel side 2 wide, four dashes of 6 and
  /// three gaps of 5⅓.
  @Test func dashesStartAndEndWhole() throws {
    let bitmap = try Self.topSide(style: .dashed)

    #expect(bitmap.isFilled(with: .red, columns: 0..<6, rows: 0..<2))
    #expect(bitmap.isFilled(with: .clear, columns: 7..<11, rows: 0..<2))
    #expect(bitmap.isFilled(with: .red, columns: 12..<17, rows: 0..<2))
    #expect(bitmap.isFilled(with: .clear, columns: 18..<22, rows: 0..<2))
    #expect(bitmap.isFilled(with: .red, columns: 23..<28, rows: 0..<2))
    #expect(bitmap.isFilled(with: .clear, columns: 29..<34, rows: 0..<2))
    #expect(bitmap.isFilled(with: .red, columns: 34..<40, rows: 0..<2))
    #expect(bitmap.isFilled(with: .clear, columns: 0..<40, rows: 2..<40))
  }

  /// Dots are as wide as the side, a whole dot at each end, spread evenly:
  /// on a 40 pixel side 2 wide, eleven dots 3.8 apart, one in the middle.
  @Test func dotsStartAndEndWhole() throws {
    let bitmap = try Self.topSide(style: .dotted)

    for column in [0, 19, 39] {
      #expect(bitmap.pixel(column: column, row: 0).alpha > 100)
    }
    #expect(bitmap.pixel(column: 2, row: 1).alpha < 100)
    #expect(bitmap.isFilled(with: .clear, columns: 0..<40, rows: 2..<40))
  }

  /// A side too short for two dashes and a gap is one dash.
  @Test func aShortDashedSideIsOneDash() throws {
    let outline = RoundedRectangle(rectangle: Rectangle(left: 0, top: 0, width: 10, height: 10))
    let border = Border(
      outline: outline, top: BorderEdge(width: 2, color: .red, style: .dashed),
      right: .none, bottom: .none, left: .none)
    let bitmap = try render([.drawBorder(border: border)], width: 10, height: 10)

    #expect(bitmap.isFilled(with: .red, columns: 0..<10, rows: 0..<2))
  }

  /// Dashes follow a rounded corner instead of stopping at it.
  @Test func dashesFollowRoundedCorners() throws {
    let outline = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 80, height: 80),
      radius: 40
    )
    let edge = BorderEdge(width: 4, color: .red, style: .dashed)

    let dashed = try render(
      [.drawBorder(border: Border(outline: outline, edge: edge))], width: 80, height: 80)
    let solid = try Self.circle(width: 4)

    // The dashed ring covers roughly half of what the solid ring covers
    // (more than half here: each side's stretch of the ring starts and ends
    // inside a dash), and nothing the solid ring does not.
    let dashedInk = dashed.bytes.count { $0 != 0 }
    let solidInk = solid.bytes.count { $0 != 0 }
    #expect(dashedInk > solidInk * 4 / 10)
    #expect(dashedInk < solidInk * 7 / 10)
    #expect(zip(dashed.bytes, solid.bytes).allSatisfy { $0 <= $1 })
  }

  /// A solid red ring 80 pixels across.
  static func circle(width: Double) throws -> Bitmap {
    let outline = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 80, height: 80),
      radius: 40
    )
    let edge = BorderEdge(width: width, color: .red)
    return try render(
      [.drawBorder(border: Border(outline: outline, edge: edge))], width: 80, height: 80)
  }
}
