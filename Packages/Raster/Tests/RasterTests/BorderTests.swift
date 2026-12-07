import DisplayList
import Raster
import Testing

/// Square borders on whole-pixel edges are exact.
@Suite struct BorderTests {
  let outline = RoundedRectangle(rectangle: Rectangle(left: 0, top: 0, width: 20, height: 20))

  @Test func uniformBorderIsBandInsideTheOutline() throws {
    let border = Border(outline: outline, edge: BorderEdge(width: 2, color: .red))

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    #expect(bitmap.count(of: .red) == 400 - 256)
    #expect(bitmap.isFilled(with: .clear, columns: 2..<18, rows: 2..<18))
  }

  @Test func eachSideHasItsOwnWidthAndColor() throws {
    let border = Border(
      outline: outline,
      top: BorderEdge(width: 2, color: .red),
      right: BorderEdge(width: 4, color: .green),
      bottom: BorderEdge(width: 6, color: .blue),
      left: BorderEdge(width: 8, color: .black)
    )

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    // The straight run of each side, a pixel clear of the joins.
    #expect(bitmap.isFilled(with: .red, columns: 9..<15, rows: 0..<2))
    #expect(bitmap.isFilled(with: .green, columns: 16..<20, rows: 3..<13))
    #expect(bitmap.isFilled(with: .blue, columns: 9..<15, rows: 14..<20))
    #expect(bitmap.isFilled(with: .black, columns: 0..<8, rows: 3..<13))
    #expect(bitmap.isFilled(with: .clear, columns: 8..<16, rows: 2..<14))
    #expect(bitmap.count(of: .clear) == 96)
  }

  @Test func sidesMeetOnTheDiagonalWithoutGaps() throws {
    let border = Border(
      outline: outline,
      top: BorderEdge(width: 5, color: .red),
      right: BorderEdge(width: 5, color: .green),
      bottom: BorderEdge(width: 5, color: .blue),
      left: BorderEdge(width: 5, color: .black)
    )

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    // In the top-left corner, above the diagonal is the top side and below
    // it the left side.
    #expect(bitmap.pixel(column: 3, row: 1) == .red)
    #expect(bitmap.pixel(column: 1, row: 3) == .black)
    // The band is wholly covered, joins included: nothing shows through.
    let band = (0..<20).flatMap { row in (0..<20).map { (row, $0) } }
      .filter { row, column in !(5..<15).contains(row) || !(5..<15).contains(column) }
    #expect(band.allSatisfy { bitmap.pixel(column: $1, row: $0).alpha == 255 })
    #expect(bitmap.count(of: .clear) == 100)
  }

  /// A pixel the diagonal crosses is a blend of the two sides' colors, as
  /// browsers antialias joins, not wholly one of them.
  @Test func joinsAreAntialiased() throws {
    let border = Border(
      outline: outline,
      top: BorderEdge(width: 5, color: .red),
      right: BorderEdge(width: 5, color: .red),
      bottom: BorderEdge(width: 5, color: .red),
      left: BorderEdge(width: 5, color: Color(red: 0, green: 0, blue: 1))
    )

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    let onTheDiagonal = bitmap.pixel(column: 2, row: 2)
    #expect(onTheDiagonal != .red)
    #expect(onTheDiagonal != .blue)
    #expect(onTheDiagonal.alpha == 255)
  }

  @Test func sideWithoutWidthDrawsNothing() throws {
    let border = Border(
      outline: outline,
      top: BorderEdge(width: 2, color: .red),
      right: .none,
      bottom: .none,
      left: .none
    )

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    #expect(bitmap.isFilled(with: .red, columns: 0..<20, rows: 0..<2))
    #expect(bitmap.count(of: .red) == 40)
  }

  @Test func sidesWiderThanTheBoxFillIt() throws {
    let border = Border(outline: outline, edge: BorderEdge(width: 15, color: .red))

    let bitmap = try render([.drawBorder(border: border)], width: 20, height: 20)

    #expect(bitmap.count(of: .red) == 400)
  }

  /// Cutting a rounded border into four sides must not lose or add any of
  /// it: its coverage is that of the same border in one color.
  @Test func roundedSidesTogetherCoverWhatOneColorCovers() throws {
    let rounded = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 60, height: 40),
      topLeft: Size(width: 30, height: 20),
      topRight: Size(width: 10, height: 10),
      bottomRight: Size(width: 0, height: 0),
      bottomLeft: Size(width: 20, height: 5)
    )
    let widths = [3.0, 9.0, 5.0, 12.0]
    let colors = [Color.red, .green, .blue, .black]
    let plain = widths.map { BorderEdge(width: $0, color: .black) }
    let mixed = zip(widths, colors).map { BorderEdge(width: $0, color: $1) }

    let expected = try render(
      [
        .drawBorder(
          border: Border(
            outline: rounded, top: plain[0], right: plain[1], bottom: plain[2], left: plain[3]))
      ],
      width: 60,
      height: 40
    )
    let actual = try render(
      [
        .drawBorder(
          border: Border(
            outline: rounded, top: mixed[0], right: mixed[1], bottom: mixed[2], left: mixed[3]))
      ],
      width: 60,
      height: 40
    )

    let expectedAlpha = stride(from: 3, to: expected.bytes.count, by: 4).map { expected.bytes[$0] }
    let actualAlpha = stride(from: 3, to: actual.bytes.count, by: 4).map { actual.bytes[$0] }
    #expect(actualAlpha == expectedAlpha)
    #expect(colors.count == 4)
  }

  @Test func roundedBorderFollowsTheOutlineInsideAndOut() throws {
    let rounded = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 40, height: 40),
      radius: 12
    )
    let border = Border(outline: rounded, edge: BorderEdge(width: 4, color: .red))

    let bitmap = try render([.drawBorder(border: border)], width: 40, height: 40)

    #expect(bitmap.pixel(column: 0, row: 0) == .clear)
    #expect(bitmap.pixel(column: 20, row: 1) == .red)
    #expect(bitmap.pixel(column: 20, row: 20) == .clear)
    // Just inside the padding box's square corner the band is still there,
    // because the inner edge is rounded too.
    #expect(bitmap.pixel(column: 4, row: 4) == .red)
  }
}
