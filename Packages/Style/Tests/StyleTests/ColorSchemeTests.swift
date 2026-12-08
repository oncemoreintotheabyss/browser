import DOM
import DocumentParser
import Style
import StyleOutput
import Testing

/// `color-scheme`, `light-dark()`, system colors, and `prefers-color-scheme`
/// (CSS Color Adjust 1, CSS Color 5 section 7, CSS Color 4 section 6.2):
/// `Tests/Fixtures/ColorScheme/`, each `<name>.html` styled once with a
/// light preference into `<name>.light.styled` and once with a dark one
/// into `<name>.dark.styled`.
struct ColorSchemeTests {
  static let names = Fixtures.names(in: "ColorScheme", withExtension: "html")

  @Test(arguments: names, [ColorScheme.light, .dark])
  func stylesToItsDump(name: String, preference: ColorScheme) throws {
    let (dom, styled) = try Self.style(name, preferring: preference)
    try Fixtures.expectGolden(
      styled.dump(dom: dom), at: "ColorScheme/\(name).\(preference.rawValue).styled")
  }

  @Test(arguments: [
    ("color-scheme", ColorScheme.light, 0xffffff as UInt32),
    ("color-scheme", .dark, 0x121212),
    ("meta", .light, 0x121212),
    ("meta", .dark, 0x121212),
  ])
  func theCanvasIsTheRootsCanvasColor(name: String, preference: ColorScheme, rgb: UInt32) throws {
    let (_, styled) = try Self.style(name, preferring: preference)
    let expected = AbsoluteColor(
      red: Double(rgb >> 16) / 255, green: Double((rgb >> 8) & 0xff) / 255,
      blue: Double(rgb & 0xff) / 255, alpha: 1)
    #expect(styled.canvasColor == expected)
  }

  @Test
  func aDocumentWithoutAPreferenceIsLight() throws {
    #expect(MediaEnvironment(width: 800, height: 600).preferredColorScheme == .light)
  }

  static func style(_ name: String, preferring preference: ColorScheme) throws
    -> (DOMTree, StyledDocument)
  {
    var document = DocumentTree()
    let root = document.parseDocument(try Fixtures.text("ColorScheme/\(name).html"))
    let environment = MediaEnvironment(width: 800, height: 600, preferredColorScheme: preference)
    let styled = StyleResolver.styleDocument(document.dom, document: root, environment: environment)
    return (document.dom, styled)
  }
}
