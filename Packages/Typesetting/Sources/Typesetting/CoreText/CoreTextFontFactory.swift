import CoreText
import DisplayList
import Foundation

/// Turns a display list ``DisplayList/Font``, which is plain data, into a
/// CoreText font, the same way a rasterizer does: so the font text is
/// shaped with is the font it is drawn with.
struct CoreTextFontFactory {
  /// The CoreText font, or nil when the face cannot be found.
  func makeFont(_ font: Font) -> CTFont? {
    guard let face = descriptor(for: font.source) else { return nil }
    guard !font.variations.isEmpty else {
      return CTFontCreateWithFontDescriptor(face, font.size, nil)
    }

    var axes: [NSNumber: NSNumber] = [:]
    for variation in font.variations {
      axes[NSNumber(value: variation.axis)] = NSNumber(value: variation.value)
    }
    let attributes = [kCTFontVariationAttribute: axes] as CFDictionary
    let varied = CTFontDescriptorCreateCopyWithAttributes(face, attributes)
    return CTFontCreateWithFontDescriptor(varied, font.size, nil)
  }

  private func descriptor(for source: FontSource) -> CTFontDescriptor? {
    switch source {
    case .installed(let postScriptName): installedDescriptor(postScriptName: postScriptName)
    // Web fonts are not loaded yet. When they are, their data arrives here
    // in a table keyed by identifier, as it does in the rasterizer.
    case .loaded: nil
    case .systemUI(let isItalic): Self.systemUIDescriptor(isItalic: isItalic)
    }
  }

  /// The system UI font, made by its UI font type since its name is
  /// private; italic through its symbolic traits. Raster makes it the same
  /// way.
  static func systemUIDescriptor(isItalic: Bool) -> CTFontDescriptor? {
    guard let upright = CTFontCreateUIFontForLanguage(.system, 0, nil) else { return nil }
    guard isItalic else { return CTFontCopyFontDescriptor(upright) }
    let italic = CTFontCreateCopyWithSymbolicTraits(
      upright, 0, nil, .traitItalic, .traitItalic)
    return italic.map(CTFontCopyFontDescriptor)
  }

  /// The descriptor of an installed face. `CTFontCreateWithName` answers an
  /// unknown name with some other font, and a private name (one starting
  /// with a dot) with a warning and some other font, so anything but the
  /// face asked for counts as not found.
  private func installedDescriptor(postScriptName: String) -> CTFontDescriptor? {
    guard !postScriptName.hasPrefix(".") else { return nil }

    let font = FontDaemon.ask { CTFontCreateWithName(postScriptName as CFString, 0, nil) }
    let foundName = CTFontCopyPostScriptName(font) as String
    guard foundName == postScriptName else { return nil }

    return CTFontCopyFontDescriptor(font)
  }
}
