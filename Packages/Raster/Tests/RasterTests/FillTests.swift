import DisplayList
import Raster
import Testing

/// Fills on whole-pixel edges are exact: no tolerance.
@Suite struct FillTests {
  @Test func surfaceStartsTransparent() throws {
    let bitmap = try render([], width: 4, height: 3)

    #expect(bitmap.width == 4)
    #expect(bitmap.height == 3)
    #expect(bitmap.count(of: .clear) == 12)
  }

  @Test func fillsExactlyTheRectangle() throws {
    let bitmap = try render(
      [.fill(left: 2, top: 1, width: 3, height: 4, color: .red)],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 2..<5, rows: 1..<5))
    #expect(bitmap.count(of: .red) == 12)
    #expect(bitmap.count(of: .clear) == 88)
  }

  @Test func laterCommandsDrawOverEarlierOnes() throws {
    let bitmap = try render(
      [
        .fill(left: 0, top: 0, width: 4, height: 4, color: .red),
        .fill(left: 2, top: 2, width: 4, height: 4, color: .blue),
      ],
      width: 6,
      height: 6
    )

    #expect(bitmap.pixel(column: 1, row: 1) == .red)
    #expect(bitmap.pixel(column: 3, row: 3) == .blue)
    #expect(bitmap.count(of: .blue) == 16)
    #expect(bitmap.count(of: .red) == 12)
  }

  @Test func blendsTranslucentColorOverWhatIsBelow() throws {
    let translucentBlack = Color(red: 0, green: 0, blue: 0, alpha: 0.6)
    let bitmap = try render(
      [
        .fill(left: 0, top: 0, width: 2, height: 1, color: .white),
        .fill(left: 1, top: 0, width: 1, height: 1, color: translucentBlack),
      ],
      width: 2,
      height: 1
    )

    #expect(bitmap.pixel(column: 0, row: 0) == .white)
    #expect(bitmap.pixel(column: 1, row: 0) == Pixel(red: 102, green: 102, blue: 102))
  }

  @Test func scaleFactorMultipliesPixelsNotCoordinates() throws {
    let bitmap = try render(
      [.fill(left: 1, top: 1, width: 2, height: 1, color: .green)],
      width: 4,
      height: 3,
      scale: 2
    )

    #expect(bitmap.width == 8)
    #expect(bitmap.height == 6)
    #expect(bitmap.scale == 2)
    #expect(bitmap.isFilled(with: .green, columns: 2..<6, rows: 2..<4))
    #expect(bitmap.count(of: .green) == 8)
  }

  @Test func roundedRectangleKeepsItsEdgesAndLosesItsCorners() throws {
    let rounded = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 40, height: 40),
      radius: 10
    )
    let bitmap = try render(
      [.fillRoundedRectangle(roundedRectangle: rounded, color: .red)],
      width: 40,
      height: 40
    )

    #expect(bitmap.pixel(column: 0, row: 0) == .clear)
    #expect(bitmap.pixel(column: 39, row: 39) == .clear)
    #expect(bitmap.pixel(column: 20, row: 0) == .red)
    #expect(bitmap.pixel(column: 0, row: 20) == .red)
    #expect(bitmap.isFilled(with: .red, columns: 10..<30, rows: 0..<40))
  }

  @Test func roundedRectangleWithoutRadiiIsTheRectangle() throws {
    let rounded = RoundedRectangle(rectangle: Rectangle(left: 1, top: 1, width: 2, height: 2))
    let bitmap = try render(
      [.fillRoundedRectangle(roundedRectangle: rounded, color: .red)],
      width: 4,
      height: 4
    )

    #expect(bitmap.count(of: .red) == 4)
    #expect(bitmap.count(of: .clear) == 12)
  }

  @Test func refusesSurfaceWithoutPixels() {
    #expect(throws: RasterError.invalidSurface(width: 0, height: 10)) {
      try render([], width: 0, height: 10)
    }
  }
}
