import CoreText
import Synchronization

/// The CoreText font for each resolved font, made once.
///
/// A CoreText font made here carries the resolved font's fallbacks as its
/// cascade list, so that CoreText looks for a missing glyph in the
/// request's later families before it turns to the system's fallbacks.
enum CoreTextFontCache {
  /// `CTFont` is immutable and CoreText documents font objects as safe to
  /// use from several threads at once.
  private struct SharedFont: @unchecked Sendable {
    let font: CTFont?
  }

  /// Enough for every font on a page; emptied when full so that it cannot
  /// grow without bound.
  private static let capacity = 512

  private static let fonts = Mutex<[ResolvedFont: SharedFont]>([:])

  /// The CoreText font for a resolved font, or nil when its first font
  /// cannot be found.
  static func font(for resolved: ResolvedFont) -> CTFont? {
    let shared = fonts.withLock { fonts in
      if let known = fonts[resolved] {
        return known
      }
      if fonts.count >= capacity {
        fonts.removeAll(keepingCapacity: true)
      }
      let made = SharedFont(font: makeFont(for: resolved))
      fonts[resolved] = made
      return made
    }
    return shared.font
  }

  private static func makeFont(for resolved: ResolvedFont) -> CTFont? {
    let factory = CoreTextFontFactory()
    guard let first = factory.makeFont(resolved.font) else { return nil }

    let cascade = resolved.fallbacks.compactMap { factory.makeFont($0) }.map {
      CTFontCopyFontDescriptor($0)
    }
    guard !cascade.isEmpty else { return first }

    let attributes = [kCTFontCascadeListAttribute: cascade] as CFDictionary
    let descriptor = CTFontDescriptorCreateCopyWithAttributes(
      CTFontCopyFontDescriptor(first), attributes)
    return CTFontCreateCopyWithAttributes(first, 0, nil, descriptor)
  }
}
