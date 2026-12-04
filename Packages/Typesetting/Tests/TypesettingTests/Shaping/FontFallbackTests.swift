import CoreText
import DisplayList
import Foundation
import Testing
import Typesetting

/// Per-character font fallback while shaping.
@Suite struct FontFallbackTests {
  static func resolved(_ families: [String], size: Double = 20) throws -> ResolvedFont {
    let request = FontRequest(families: families.map { .named($0) }, size: size)
    return try #require(FontResolver().resolve(request))
  }

  static func shape(_ text: String, families: [String] = ["Helvetica"]) throws -> [ShapedRun] {
    TextShaper().shape(text, font: try resolved(families), direction: .leftToRight)
  }

  static func postScriptName(of font: Font) -> String? {
    guard case .installed(let postScriptName) = font.source else { return nil }

    return postScriptName
  }

  /// Whether a rasterizer would find the font: Raster draws a run only when
  /// `CTFontCreateWithName` answers with the very face that was named.
  static func isFindableByName(_ font: Font) -> Bool {
    guard let name = postScriptName(of: font), !name.hasPrefix(".") else { return false }

    let found = CTFontCreateWithName(name as CFString, font.size, nil)
    return CTFontCopyPostScriptName(found) as String == name
  }

  @Test func anEmojiSplitsTheRunAcrossFonts() throws {
    let runs = try Self.shape("a😀b")

    #expect(runs.map(\.range) == [0..<1, 1..<3, 3..<4])
    #expect(
      runs.map { Self.postScriptName(of: $0.font) } == [
        "Helvetica", "AppleColorEmoji", "Helvetica",
      ])
    #expect(runs[1].glyphs.map(\.cluster) == [1])
    #expect(runs[1].glyphs.allSatisfy { $0.identifier != 0 })
    #expect(runs.allSatisfy { $0.advance > 0 })
  }

  @Test func fallbackRunsKeepTheRequestedSize() throws {
    let runs = try Self.shape("a😀b")

    #expect(runs.map(\.font.size) == [20, 20, 20])
  }

  @Test func eachRunIsPositionedFromItsOwnOrigin() throws {
    let runs = try Self.shape("a😀b")

    #expect(runs.allSatisfy { $0.glyphs.first?.position == .zero })
  }

  @Test(arguments: [
    "שלום עולם",  // Hebrew
    "مرحبا بالعالم",  // Arabic
    "こんにちは世界",  // Japanese
    "你好，世界",  // Chinese
    "안녕하세요",  // Korean
    "Привет, мир",  // Cyrillic
    "Γειά σου Κόσμε",  // Greek
    "नमस्ते दुनिया",  // Devanagari
    "สวัสดีชาวโลก",  // Thai
    "👩‍👩‍👧‍👦🇯🇵👍🏽",  // Emoji sequences
    "∑∫√≠≤",  // Mathematical operators
  ])
  func everyScriptGetsRealGlyphsInFontsARasterizerCanFind(text: String) throws {
    let runs = try Self.shape(text)
    let glyphs = runs.flatMap(\.glyphs)

    #expect(!glyphs.isEmpty)
    #expect(glyphs.allSatisfy { $0.identifier != 0 })
    #expect(
      runs.allSatisfy { Self.isFindableByName($0.font) },
      "\(runs.map { Self.postScriptName(of: $0.font) })")
    #expect(runs.map(\.advance).reduce(0, +) > 0)
  }

  @Test func theRequestsLaterFamiliesAreTriedBeforeTheSystems() throws {
    // Apple Color Emoji has no letters. Alone, CoreText picks the fallback;
    // with Courier next in the request, Courier must be it.
    let alone = try Self.shape("abc", families: ["Apple Color Emoji"])
    let withCourier = try Self.shape("abc", families: ["Apple Color Emoji", "Courier"])

    #expect(alone.map { Self.postScriptName(of: $0.font) } != ["Courier"])
    #expect(withCourier.map { Self.postScriptName(of: $0.font) } == ["Courier"])
    #expect(
      withCourier.first?.font
        == (try Self.resolved(["Apple Color Emoji", "Courier"]).fallbacks.first))
  }

  @Test func theFirstFamilyIsUsedWhereverItHasTheGlyph() throws {
    let runs = try Self.shape("a😀", families: ["Courier", "Apple Color Emoji"])

    #expect(runs.map { Self.postScriptName(of: $0.font) } == ["Courier", "AppleColorEmoji"])
  }

  @Test func aCharacterNoFontHasStillOccupiesItsCluster() throws {
    // U+10FFFF is a noncharacter: no font has a glyph for it.
    let runs = try Self.shape("a\u{10FFFF}b")
    let clusters = runs.flatMap(\.glyphs).map(\.cluster)

    #expect(clusters.first == 0)
    #expect(clusters.last == 3)
    #expect(runs.first?.range.lowerBound == 0)
    #expect(runs.last?.range.upperBound == 4)
  }
}
