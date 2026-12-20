import CoreGraphics
import CoreText
import DisplayList
import Foundation
import Typesetting

/// Turns a display list ``Font``, which is plain data, back into a CoreText
/// font.
struct FontResolver {
  /// Font files for `FontSource.loaded`, by identifier.
  let fontData: [FontIdentifier: Data]

  /// The CoreText font, or nil when the face cannot be found.
  func resolve(_ font: Font) -> CTFont? {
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
    case .loaded(let identifier): loadedDescriptor(identifier: identifier)
    case .systemUI(let isItalic): Self.systemUIDescriptor(isItalic: isItalic)
    }
  }

  /// The system UI font, made the only public way there is: by its UI
  /// font type, not by name. Italic through its symbolic traits.
  static func systemUIDescriptor(isItalic: Bool) -> CTFontDescriptor? {
    guard let upright = CTFontCreateUIFontForLanguage(.system, 0, nil) else { return nil }
    guard isItalic else { return CTFontCopyFontDescriptor(upright) }
    let italic = CTFontCreateCopyWithSymbolicTraits(
      upright, 0, nil, .traitItalic, .traitItalic)
    return italic.map(CTFontCopyFontDescriptor)
  }

  /// The descriptor of an installed face. `CTFontCreateWithName` answers an
  /// unknown name with a fallback font, in which the run's glyph identifiers
  /// would be wrong, so anything but the face asked for counts as not found.
  /// It waits on the system's font daemon, so it goes through Typesetting's
  /// `FontDaemon`, the process's one lock for such calls.
  private func installedDescriptor(postScriptName: String) -> CTFontDescriptor? {
    let font = FontDaemon.ask { CTFontCreateWithName(postScriptName as CFString, 0, nil) }
    let foundName = CTFontCopyPostScriptName(font) as String
    guard foundName == postScriptName else { return nil }

    return CTFontCopyFontDescriptor(font)
  }

  private func loadedDescriptor(identifier: FontIdentifier) -> CTFontDescriptor? {
    guard let data = fontData[identifier] else { return nil }

    return CTFontManagerCreateFontDescriptorFromData(data as CFData)
  }
}
