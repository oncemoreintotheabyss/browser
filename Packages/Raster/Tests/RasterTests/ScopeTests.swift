import DisplayList
import Raster
import Testing

/// Clips, transforms, and opacity groups on whole-pixel edges are exact.
@Suite struct ScopeTests {
  let everything = Command.fill(left: -100, top: -100, width: 200, height: 200, color: .red)

  @Test func clipLimitsDrawingUntilItIsPopped() throws {
    let bitmap = try render(
      [
        .pushClip(rectangle: Rectangle(left: 2, top: 2, width: 4, height: 4)),
        everything,
        .popClip,
        .fill(left: 0, top: 0, width: 1, height: 1, color: .blue),
      ],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 2..<6, rows: 2..<6))
    #expect(bitmap.count(of: .red) == 16)
    #expect(bitmap.pixel(column: 0, row: 0) == .blue)
  }

  @Test func nestedClipsIntersect() throws {
    let bitmap = try render(
      [
        .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 6, height: 6)),
        .pushClip(rectangle: Rectangle(left: 4, top: 4, width: 6, height: 6)),
        everything,
        .popClip,
        .popClip,
      ],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 4..<6, rows: 4..<6))
    #expect(bitmap.count(of: .red) == 4)
  }

  @Test func roundedClipCutsCorners() throws {
    let rounded = RoundedRectangle(
      rectangle: Rectangle(left: 0, top: 0, width: 40, height: 40),
      radius: 10
    )
    let bitmap = try render(
      [.pushRoundedClip(roundedRectangle: rounded), everything, .popClip],
      width: 40,
      height: 40
    )

    #expect(bitmap.pixel(column: 0, row: 0) == .clear)
    #expect(bitmap.pixel(column: 39, row: 0) == .clear)
    #expect(bitmap.pixel(column: 20, row: 20) == .red)
    #expect(bitmap.pixel(column: 20, row: 0) == .red)
  }

  @Test func translationMovesWhatIsDrawn() throws {
    let translation = AffineTransform(
      scaleX: 1,
      shearY: 0,
      shearX: 0,
      scaleY: 1,
      translationX: 3,
      translationY: 5
    )
    let bitmap = try render(
      [
        .pushTransform(transform: translation),
        .fill(left: 0, top: 0, width: 2, height: 2, color: .red),
        .popTransform,
        .fill(left: 0, top: 0, width: 1, height: 1, color: .blue),
      ],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 3..<5, rows: 5..<7))
    #expect(bitmap.count(of: .red) == 4)
    #expect(bitmap.pixel(column: 0, row: 0) == .blue)
  }

  /// A quarter turn clockwise on screen takes `(x, y)` to `(-y, x)`.
  @Test func innerTransformAppliesBeforeOuter() throws {
    let translation = AffineTransform(
      scaleX: 1,
      shearY: 0,
      shearX: 0,
      scaleY: 1,
      translationX: 5,
      translationY: 5
    )
    let quarterTurn = AffineTransform(
      scaleX: 0,
      shearY: 1,
      shearX: -1,
      scaleY: 0,
      translationX: 0,
      translationY: 0
    )
    let bitmap = try render(
      [
        .pushTransform(transform: translation),
        .pushTransform(transform: quarterTurn),
        .fill(left: 0, top: 0, width: 4, height: 2, color: .red),
        .popTransform,
        .popTransform,
      ],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 3..<5, rows: 5..<9))
    #expect(bitmap.count(of: .red) == 8)
  }

  @Test func clipIsTransformedWithTheRestOfTheDrawing() throws {
    let double = AffineTransform(
      scaleX: 2,
      shearY: 0,
      shearX: 0,
      scaleY: 2,
      translationX: 0,
      translationY: 0
    )
    let bitmap = try render(
      [
        .pushTransform(transform: double),
        .pushClip(rectangle: Rectangle(left: 1, top: 1, width: 2, height: 2)),
        everything,
        .popClip,
        .popTransform,
      ],
      width: 10,
      height: 10
    )

    #expect(bitmap.isFilled(with: .red, columns: 2..<6, rows: 2..<6))
    #expect(bitmap.count(of: .red) == 16)
  }

  @Test func opacityGroupFadesItsContentsAsOne() throws {
    let bitmap = try render(
      [
        .fill(left: 0, top: 0, width: 6, height: 2, color: .white),
        .pushOpacity(opacity: 0.6),
        .fill(left: 0, top: 0, width: 4, height: 2, color: .black),
        .fill(left: 2, top: 0, width: 4, height: 2, color: .black),
        .popOpacity,
      ],
      width: 6,
      height: 2
    )

    // Where the two fills overlap is no darker than where there is one.
    #expect(bitmap.count(of: Pixel(red: 102, green: 102, blue: 102)) == 12)
  }

  @Test func toleratesListsThatDoNotBalance() throws {
    let bitmap = try render(
      [
        .popClip,
        .pushClip(rectangle: Rectangle(left: 0, top: 0, width: 2, height: 2)),
        .pushOpacity(opacity: 0.5),
        .popTransform,
        everything,
      ],
      width: 4,
      height: 4
    )

    // The stray pop is ignored, `popTransform` closes the opacity group,
    // and the clip left open still applies to the fill.
    #expect(bitmap.count(of: .red) == 4)
    #expect(bitmap.count(of: .clear) == 12)
  }
}
