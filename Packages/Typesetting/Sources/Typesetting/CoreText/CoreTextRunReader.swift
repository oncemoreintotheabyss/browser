import CoreGraphics
import CoreText
import DisplayList
import Foundation

/// Reads the glyph runs of a CoreText line into plain data.
struct CoreTextRunReader {
  /// The fonts that were asked for, by PostScript name. A run in one of
  /// these is given the very `Font` value that was asked for; a run in any
  /// other font is one CoreText fell back to, and is described from the
  /// CoreText font.
  private let requestedFonts: [String: Font]

  init(resolved: ResolvedFont) {
    var requestedFonts: [String: Font] = [:]
    for font in [resolved.font] + resolved.fallbacks {
      let postScriptName: String
      switch font.source {
      case .installed(let name):
        postScriptName = name
      case .systemUI:
        // Its name is private, but it is what CoreText reports for runs in
        // it.
        guard let made = CoreTextFontFactory().makeFont(font) else { continue }
        postScriptName = CTFontCopyPostScriptName(made) as String
      case .loaded:
        continue
      }
      requestedFonts[postScriptName] = requestedFonts[postScriptName] ?? font
    }
    self.requestedFonts = requestedFonts
  }

  /// The line's runs in drawing order, each positioned from its own origin.
  func runs(of line: CTLine) -> [ShapedRun] {
    guard let coreTextRuns = CTLineGetGlyphRuns(line) as? [CTRun] else { return [] }

    var runs: [ShapedRun] = []
    // The line does not always start at zero: CoreText hangs the trailing
    // white space of a right-to-left line to the left of it, at a negative
    // position. The first glyph is where the pen starts.
    var origin = coreTextRuns.first.map(Self.firstGlyphPosition) ?? 0
    for coreTextRun in coreTextRuns {
      let run = shapedRun(from: coreTextRun, origin: origin)
      origin += run.advance
      runs.append(run)
    }
    return runs
  }

  /// Where a run's first glyph is along the line, or zero for a run with
  /// no glyphs.
  private static func firstGlyphPosition(of run: CTRun) -> Double {
    guard CTRunGetGlyphCount(run) > 0 else { return 0 }

    var position = CGPoint.zero
    CTRunGetPositions(run, CFRange(location: 0, length: 1), &position)
    return Double(position.x)
  }

  /// One run. CoreText positions glyphs from the start of the line with
  /// `y` growing upward; a shaped run positions them from its own origin
  /// with `y` growing downward.
  private func shapedRun(from run: CTRun, origin: Double) -> ShapedRun {
    let count = CTRunGetGlyphCount(run)
    let whole = CFRange(location: 0, length: 0)
    var identifiers = [CGGlyph](repeating: 0, count: count)
    var positions = [CGPoint](repeating: .zero, count: count)
    var advances = [CGSize](repeating: .zero, count: count)
    var indices = [CFIndex](repeating: 0, count: count)
    CTRunGetGlyphs(run, whole, &identifiers)
    CTRunGetPositions(run, whole, &positions)
    CTRunGetAdvances(run, whole, &advances)
    CTRunGetStringIndices(run, whole, &indices)

    let glyphs = (0..<count).map { index in
      ShapedGlyph(
        identifier: identifiers[index],
        position: Point(x: Double(positions[index].x) - origin, y: -Double(positions[index].y)),
        advance: Double(advances[index].width),
        cluster: indices[index]
      )
    }
    let stringRange = CTRunGetStringRange(run)
    let isRightToLeft = CTRunGetStatus(run).contains(.rightToLeft)
    return ShapedRun(
      font: font(of: run),
      glyphs: glyphs,
      range: stringRange.location..<(stringRange.location + stringRange.length),
      direction: isRightToLeft ? .rightToLeft : .leftToRight,
      advance: CTRunGetTypographicBounds(run, whole, nil, nil, nil)
    )
  }

  private func font(of run: CTRun) -> Font {
    let attributes = CTRunGetAttributes(run) as NSDictionary
    // Every run of a line made by `TextShaper` has a font: it is the one
    // attribute the shaper always sets.
    // swiftlint:disable:next force_cast
    let coreTextFont = attributes[kCTFontAttributeName] as! CTFont
    let postScriptName = CTFontCopyPostScriptName(coreTextFont) as String
    if let requested = requestedFonts[postScriptName] {
      return requested
    }
    // CoreText may fall back to the system UI font, whose private name no
    // consumer can make a font from; name it by its source instead.
    let isSystemUI = postScriptName.hasPrefix(".SF")
    let traits = CTFontGetSymbolicTraits(coreTextFont)
    return Font(
      source: isSystemUI
        ? .systemUI(isItalic: traits.contains(.traitItalic))
        : .installed(postScriptName: postScriptName),
      size: Double(CTFontGetSize(coreTextFont)),
      variations: variations(of: coreTextFont)
    )
  }

  /// The axis values of a variable font, ordered by axis as a display list
  /// font wants them. Empty for a static font.
  private func variations(of font: CTFont) -> [DisplayList::FontVariation] {
    guard let axes = CTFontCopyVariation(font) as? [NSNumber: NSNumber] else { return [] }

    return
      axes
      .map { DisplayList::FontVariation(axis: $0.key.uint32Value, value: $0.value.doubleValue) }
      .sorted { $0.axis < $1.axis }
  }
}
