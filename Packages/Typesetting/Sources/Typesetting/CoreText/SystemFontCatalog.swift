import CoreText
import Foundation
import Synchronization

/// The fonts installed on the system, as CoreText lists them.
///
/// Every query goes through one lock, one at a time, and its answer is
/// remembered for the life of the process. The lock is not a nicety:
/// `CTFontDescriptorCreateMatchingFontDescriptors` asks the system's font
/// daemon and waits for the reply, and several of those in flight at once
/// from one process stop being answered (seen on macOS 27.2).
struct SystemFontCatalog: FontCatalog {
  /// Faces by lowercased family name.
  private static let knownFamilies = Mutex<[String: [FontFace]]>([:])

  func faces(inFamily name: String) -> [FontFace] {
    let key = name.lowercased()
    return Self.knownFamilies.withLock { families in
      if let known = families[key] {
        return known
      }
      let found = Self.queryFaces(inFamily: name)
      families[key] = found
      return found
    }
  }

  private static func queryFaces(inFamily name: String) -> [FontFace] {
    let attributes = [kCTFontFamilyNameAttribute: name] as CFDictionary
    let query = CTFontDescriptorCreateWithAttributes(attributes)
    let mandatory = Set([kCTFontFamilyNameAttribute as String]) as CFSet
    let matches = CTFontDescriptorCreateMatchingFontDescriptors(query, mandatory)
    guard let descriptors = matches as? [CTFontDescriptor] else { return [] }

    return descriptors.compactMap(face(from:))
  }

  /// The face a descriptor describes. Nil for a face without a name, and
  /// for the system's private faces: their PostScript names start with a
  /// dot and cannot be turned back into a font by name, so a display list
  /// could not carry them.
  private static func face(from descriptor: CTFontDescriptor) -> FontFace? {
    guard
      let postScriptName = attribute(kCTFontNameAttribute, of: descriptor) as? String,
      let family = attribute(kCTFontFamilyNameAttribute, of: descriptor) as? String,
      !postScriptName.hasPrefix(".")
    else { return nil }

    let traits = attribute(kCTFontTraitsAttribute, of: descriptor) as? [String: Any] ?? [:]
    let weightTrait = traits[kCTFontWeightTrait as String] as? Double ?? 0
    let widthTrait = traits[kCTFontWidthTrait as String] as? Double ?? 0
    let symbolicTraits = traits[kCTFontSymbolicTrait as String] as? UInt32 ?? 0
    let isItalic = CTFontSymbolicTraits(rawValue: symbolicTraits).contains(.traitItalic)
    return FontFace(
      postScriptName: postScriptName,
      family: family,
      weight: CoreTextTraitScale.weight(fromTrait: weightTrait),
      stretch: CoreTextTraitScale.stretch(fromTrait: widthTrait),
      isSlanted: isItalic
    )
  }

  private static func attribute(_ name: CFString, of descriptor: CTFontDescriptor) -> Any? {
    CTFontDescriptorCopyAttribute(descriptor, name)
  }
}
