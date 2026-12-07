import CoreText
import DisplayList
import Foundation
import Testing
import Typesetting

/// Resolution against the fonts that ship with every macOS and iOS.
@Suite struct FontResolverTests {
  static func postScriptName(of font: Font?) -> String? {
    guard case .installed(let postScriptName) = font?.source else { return nil }

    return postScriptName
  }

  static func resolvedName(
    _ families: [FontFamily],
    weight: Double = 400,
    style: FontStyle = .normal
  ) -> String? {
    let request = FontRequest(families: families, weight: weight, style: style, size: 16)
    return postScriptName(of: FontResolver().resolve(request)?.font)
  }

  @Test(arguments: [
    ("Helvetica", 400.0, FontStyle.normal, "Helvetica"),
    ("Helvetica", 700, .normal, "Helvetica-Bold"),
    ("Helvetica", 400, .oblique, "Helvetica-Oblique"),
    ("Helvetica", 700, .italic, "Helvetica-BoldOblique"),
    ("Times New Roman", 400, .italic, "TimesNewRomanPS-ItalicMT"),
    ("Times New Roman", 900, .normal, "TimesNewRomanPS-BoldMT"),
    ("Courier", 600, .normal, "Courier-Bold"),
  ])
  func choosesTheFaceOfANamedFamily(
    family: String, weight: Double, style: FontStyle, expected: String
  ) {
    #expect(Self.resolvedName([.named(family)], weight: weight, style: style) == expected)
  }

  @Test(arguments: [GenericFontFamily.systemUI, .uiSansSerif])
  func systemFamiliesAreTheSystemUIFont(family: GenericFontFamily) throws {
    let request = FontRequest(families: [.generic(family)], weight: 700, style: .italic, size: 13)
    let font = try #require(FontResolver().resolve(request)).font

    #expect(font.source == .systemUI(isItalic: true))
    #expect(font.variations == [FontVariation(axis: 0x7767_6874, value: 700)])
  }

  @Test func textShapedInTheSystemFontKeepsItsSource() throws {
    let request = FontRequest(
      families: [.generic(.systemUI)], weight: 400, style: .normal, size: 13)
    let resolved = try #require(FontResolver().resolve(request))
    let runs = TextShaper().shape("Hello", font: resolved, direction: .leftToRight)

    #expect(runs.count == 1)
    #expect(runs.first?.font == resolved.font)
    #expect((TextShaper().metrics(of: resolved)?.ascent ?? 0) > 0)
  }

  @Test func synthesizesBoldAndObliqueWhenTheFamilyHasNoSuchFace() throws {
    // Zapfino ships with macOS as a single regular face.
    let request = FontRequest(
      families: [.named("Zapfino")], weight: 700, style: .italic, size: 16)
    let font = try #require(FontResolver().resolve(request)).font

    #expect(font.syntheticBold)
    #expect(font.syntheticOblique)
  }

  @Test(arguments: [(700.0, FontStyle.normal), (400, .italic), (400, .normal), (500, .normal)])
  func synthesizesNothingWhenTheFaceHasIt(weight: Double, style: FontStyle) throws {
    let request = FontRequest(
      families: [.named("Helvetica")], weight: weight, style: style, size: 16)
    let font = try #require(FontResolver().resolve(request)).font

    #expect(!font.syntheticBold)
    #expect(!font.syntheticOblique)
  }

  @Test func familyNamesIgnoreCase() {
    #expect(Self.resolvedName([.named("times NEW roman")]) == "TimesNewRomanPSMT")
  }

  @Test func reportsWhatTheFaceReallyIs() throws {
    let request = FontRequest(
      families: [.named("Times New Roman")], weight: 900, style: .italic, size: 20)
    let resolved = try #require(FontResolver().resolve(request))

    #expect(resolved.family == "Times New Roman")
    #expect(resolved.weight == 700)
    #expect(resolved.stretch == 100)
    #expect(resolved.isSlanted)
    #expect(resolved.font.size == 20)
    #expect(resolved.font.variations.isEmpty)
  }

  @Test func skipsFamiliesThatAreNotInstalled() {
    let families: [FontFamily] = [.named("No Such Family"), .named("Courier"), .named("Helvetica")]
    #expect(Self.resolvedName(families) == "Courier")
  }

  @Test func laterFamiliesBecomeFallbacksInOrder() throws {
    let families: [FontFamily] = [
      .named("Courier"), .named("No Such Family"), .named("Helvetica"), .named("Courier"),
      .generic(.serif),
    ]
    let request = FontRequest(families: families, weight: 700, size: 12)
    let resolved = try #require(FontResolver().resolve(request))

    #expect(
      resolved.fallbacks.map { Self.postScriptName(of: $0) } == ["Helvetica-Bold", "Times-Bold"])
    #expect(resolved.fallbacks.allSatisfy { $0.size == 12 })
  }

  @Test func nothingInstalledFallsBackToTheDefaultFamily() {
    #expect(Self.resolvedName([.named("No Such Family")]) == Self.resolvedName([.generic(.serif)]))
    #expect(Self.resolvedName([]) == Self.resolvedName([.generic(.serif)]))
    #expect(Self.resolvedName([]) != nil)
  }

  /// Every generic family but the two that are the system UI font
  /// (`systemFamiliesAreTheSystemUIFont`) is an installed face.
  @Test(arguments: GenericFontFamily.allCases.filter { $0 != .systemUI && $0 != .uiSansSerif })
  func everyGenericFamilyResolvesToAFontARasterizerCanFind(generic: GenericFontFamily) throws {
    let name = try #require(Self.resolvedName([.generic(generic)]))

    // What Raster does with `FontSource.installed`.
    let found = CTFontCreateWithName(name as CFString, 16, nil)
    #expect(CTFontCopyPostScriptName(found) as String == name)
  }

  @Test func genericFamiliesDifferWhereItMatters() {
    let serif = Self.resolvedName([.generic(.serif)])
    let sansSerif = Self.resolvedName([.generic(.sansSerif)])
    let monospace = Self.resolvedName([.generic(.monospace)])
    #expect(Set([serif, sansSerif, monospace]).count == 3)
    #expect(Self.resolvedName([.generic(.emoji)]) == "AppleColorEmoji")
  }

  @Test func genericFamiliesTakeWeightAndStyle() {
    #expect(
      Self.resolvedName([.generic(.sansSerif)], weight: 700, style: .italic)
        == "Helvetica-BoldOblique")
  }
}
