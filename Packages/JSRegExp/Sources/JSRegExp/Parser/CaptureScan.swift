/// What the parser must know about a pattern before parsing it: how many capturing groups it has,
/// and whether any has a name.
///
/// Without `u` or `v`, whether `\5` is a backreference depends on the groups after it (B.1.2,
/// AtomEscape), and whether `\k` is one depends on whether the pattern has a GroupName anywhere
/// (B.1.2.9 ParsePattern, which parses a second time with [+NamedCaptureGroups] if it does). This
/// scan answers both up front, so the pattern is parsed once.
struct CaptureScan {
  /// The number of `(` that open a capturing group (CountLeftCapturingParensWithin).
  private(set) var captureCount = 0

  /// Whether some group is written `(?<name>`.
  private(set) var hasGroupName = false

  /// Scans `characters`, skipping escapes and character classes, which nest with `v`.
  init(characters: [UInt32], isUnicodeSetsMode: Bool) {
    var index = 0
    var classDepth = 0
    while index < characters.count {
      let character = characters[index]
      if character == backslash {
        index += 2
        continue
      }
      if classDepth > 0 {
        classDepth += classDepthChange(of: character, isUnicodeSetsMode: isUnicodeSetsMode)
      } else if character == openBracket {
        classDepth = 1
      } else if character == openParenthesis {
        countGroup(openingAt: index, in: characters)
      }
      index += 1
    }
  }

  private func classDepthChange(of character: UInt32, isUnicodeSetsMode: Bool) -> Int {
    if character == closeBracket { return -1 }
    return isUnicodeSetsMode && character == openBracket ? 1 : 0
  }

  private mutating func countGroup(openingAt index: Int, in characters: [UInt32]) {
    func character(_ offset: Int) -> UInt32? {
      index + offset < characters.count ? characters[index + offset] : nil
    }
    guard character(1) == questionMark else {
      captureCount += 1
      return
    }
    guard character(2) == lessThan, character(3) != equalsSign, character(3) != exclamationMark
    else { return }
    captureCount += 1
    hasGroupName = true
  }
}

private let backslash = UInt32(0x5C)
private let openBracket = UInt32(0x5B)
private let closeBracket = UInt32(0x5D)
private let openParenthesis = UInt32(0x28)
private let questionMark = UInt32(0x3F)
private let lessThan = UInt32(0x3C)
private let equalsSign = UInt32(0x3D)
private let exclamationMark = UInt32(0x21)
