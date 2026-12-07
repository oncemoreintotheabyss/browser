import DisplayList
import Testing

/// Pins the JSON shape of each command: `every-command.json` must decode to
/// exactly the values built here.
@Suite struct EveryCommandTests {
  let small = Rectangle(left: 1, top: 2, width: 3, height: 4)
  let large = Rectangle(left: 1, top: 2, width: 30, height: 40)

  @Test func decodesStateCommands() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let transform = AffineTransform(
      scaleX: 1,
      shearY: 2,
      shearX: 3,
      scaleY: 4,
      translationX: 5,
      translationY: 6
    )
    let rounded = RoundedRectangle(
      rectangle: large,
      topLeft: Size(width: 1, height: 2),
      topRight: Size(width: 3, height: 4),
      bottomRight: Size(width: 5, height: 6),
      bottomLeft: Size(width: 7, height: 8)
    )

    #expect(commands[0] == .pushTransform(transform: transform))
    #expect(commands[1] == .pushClip(rectangle: small))
    #expect(commands[2] == .pushRoundedClip(roundedRectangle: rounded))
    #expect(commands[3] == .pushOpacity(opacity: 0.25))
    #expect(commands[15...] == [.popOpacity, .popClip, .popClip, .popTransform])
  }

  @Test func decodesFills() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let color = Color(red: 0.25, green: 0.5, blue: 0.75)
    let rounded = RoundedRectangle(rectangle: large, radius: 5)

    #expect(commands[4] == .fillRectangle(rectangle: small, color: color))
    #expect(commands[5] == .fillRoundedRectangle(roundedRectangle: rounded, color: .black))
  }

  @Test func decodesBorder() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let border = Border(
      outline: RoundedRectangle(rectangle: large),
      top: BorderEdge(width: 1, color: .black),
      right: BorderEdge(width: 2, color: .white, style: .dashed),
      bottom: BorderEdge(width: 3, color: .black, style: .dotted),
      left: .none
    )

    #expect(commands[6] == .drawBorder(border: border))
  }

  @Test func decodesGlyphRuns() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let installed = GlyphRun(
      font: Font(source: .installed(postScriptName: "Helvetica"), size: 16),
      origin: Point(x: 10, y: 20),
      glyphs: [
        Glyph(identifier: 43, position: .zero),
        Glyph(identifier: 76, position: Point(x: 11.5, y: 0)),
      ],
      color: .black
    )
    let weight = FontVariation(axis: 0x7767_6874, value: 650)
    let source = FontSource.loaded(identifier: FontIdentifier(rawValue: 7))
    let loaded = GlyphRun(
      font: Font(source: source, size: 12.5, variations: [weight]),
      origin: .zero,
      glyphs: [],
      color: .white
    )

    #expect(commands[7] == .drawGlyphRun(glyphRun: installed))
    #expect(commands[8] == .drawGlyphRun(glyphRun: loaded))
  }

  @Test func decodesGradients() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let black = GradientStop(offset: 0, color: .black)
    let white = GradientStop(offset: 1, color: .white)

    #expect(
      commands[10]
        == .fillGradient(
          rectangle: large,
          gradient: .linear(
            start: Point(x: 1, y: 2), end: Point(x: 31, y: 2), stops: [black, white])
        ))
    #expect(
      commands[11]
        == .fillGradient(
          rectangle: large,
          gradient: .radial(
            center: Point(x: 16, y: 22), radii: Size(width: 15, height: 20),
            stops: [GradientStop(offset: 0.5, color: .white)])))
    #expect(
      commands[12]
        == .fillGradient(
          rectangle: large,
          gradient: .conic(center: Point(x: 16, y: 22), startAngle: 45, stops: [])))
  }

  @Test func decodesShadows() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let box = RoundedRectangle(
      rectangle: large, topLeft: Size(width: 5, height: 5), topRight: .zero, bottomRight: .zero,
      bottomLeft: .zero)
    let shadow = BoxShadow(
      box: box, offset: Point(x: 2, y: 3), blur: 4, spread: 1,
      color: Color(red: 0, green: 0, blue: 0, alpha: 0.5), isInset: true)
    let run = GlyphRun(
      font: Font(source: .installed(postScriptName: "Helvetica"), size: 16),
      origin: Point(x: 10, y: 20),
      glyphs: [Glyph(identifier: 43, position: .zero)],
      color: .black
    )

    #expect(commands[13] == .drawBoxShadow(boxShadow: shadow))
    #expect(
      commands[14]
        == .drawTextShadow(
          glyphRun: run, shadow: TextShadow(offset: Point(x: 1, y: 1), blur: 2, color: .white)))
  }

  @Test func decodesImage() throws {
    let commands = try Fixture.everyCommand.displayList().commands
    let source = Rectangle(left: 0, top: 0, width: 64, height: 32)

    #expect(
      commands[9]
        == .drawImage(image: ImageIdentifier(rawValue: 9), source: source, destination: small)
    )
  }
}
