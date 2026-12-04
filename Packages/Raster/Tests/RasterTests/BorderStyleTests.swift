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

  /// Until dashes and dots are drawn, they are a solid line: the width and
  /// color are still correct.
  @Test(arguments: [BorderStyle.dashed, .dotted])
  func dashesAndDotsAreSolidForNow(style: BorderStyle) throws {
    let bitmap = try Self.bitmap(style: style, width: 2)

    #expect(bitmap.count(of: .red) == 400 - 256)
  }
}
