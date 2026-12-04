import ICU

/// A script, as the system's ICU numbers it (`UScriptCode`). The numbers
/// are only compared, never interpreted, apart from the two below.
typealias ScriptCode = Int32

extension Unicode.Scalar {
  /// The scalar's Script property.
  var scriptCode: ScriptCode {
    u_getIntPropertyValue(UChar32(value), UCHAR_SCRIPT)
  }
}

/// The script of each character of a text once the characters that belong
/// to no script of their own have taken a neighbor's.
enum ScriptResolver {
  /// `USCRIPT_COMMON`: punctuation, digits, spaces, symbols. The SDK's ICU
  /// module does not ship `uscript.h`, so the value is written out; ICU
  /// documents it as stable.
  static let common: ScriptCode = 0

  /// `USCRIPT_INHERITED`: combining marks.
  static let inherited: ScriptCode = 1

  /// One script per scalar. A Common or Inherited character takes the
  /// script of the nearest character before it that has one, or failing
  /// that the nearest after it, so that a space or a comma does not split
  /// a run. Text with no script at all is Common throughout.
  static func scripts(of scalars: [Unicode.Scalar]) -> [ScriptCode] {
    var scripts = scalars.map(\.scriptCode)
    var current: ScriptCode?
    for index in scripts.indices {
      if scripts[index] == common || scripts[index] == inherited {
        scripts[index] = current ?? common
      } else {
        current = scripts[index]
      }
    }
    guard let firstReal = scripts.firstIndex(where: { $0 != common }) else { return scripts }

    for index in 0..<firstReal {
      scripts[index] = scripts[firstReal]
    }
    return scripts
  }
}
