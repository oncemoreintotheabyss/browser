/// Rules X1 to X8: embedding levels from the explicit formatting
/// characters, and character types changed by overrides.
struct BidiExplicitLevels {
  /// One entry of the directional status stack.
  private struct Status {
    var level: UInt8
    var override: BidiClass?
    var isIsolate: Bool
  }

  /// The deepest embedding level: max_depth in definition BD2.
  static let maximumDepth: UInt8 = 125

  /// The embedding level of each character.
  private(set) var levels: [UInt8]

  /// The type of each character after overrides.
  private(set) var classes: [BidiClass]

  private let originalClasses: [BidiClass]
  private let pairs: BidiIsolatePairs
  private var stack: [Status]
  private var overflowIsolates = 0
  private var overflowEmbeddings = 0
  private var validIsolates = 0

  init(classes: [BidiClass], pairs: BidiIsolatePairs, baseLevel: UInt8) {
    originalClasses = classes
    self.classes = classes
    self.pairs = pairs
    levels = [UInt8](repeating: baseLevel, count: classes.count)
    stack = [Status(level: baseLevel, override: nil, isIsolate: false)]
    for index in classes.indices {
      process(index)
    }
  }

  private var current: Status {
    // The stack starts with the paragraph's entry, which is never popped.
    stack[stack.count - 1]
  }

  private mutating func process(_ index: Int) {
    switch originalClasses[index] {
    case .boundaryNeutral, .paragraphSeparator: break
    case .firstStrongIsolate: isolate(index, rightToLeft: firstStrongIsRightToLeft(after: index))
    case .leftToRightEmbedding: embed(rightToLeft: false, override: nil)
    case .leftToRightIsolate: isolate(index, rightToLeft: false)
    case .leftToRightOverride: embed(rightToLeft: false, override: .leftToRight)
    case .popDirectionalFormat: popEmbedding()
    case .popDirectionalIsolate: popIsolate(index)
    case .rightToLeftEmbedding: embed(rightToLeft: true, override: nil)
    case .rightToLeftIsolate: isolate(index, rightToLeft: true)
    case .rightToLeftOverride: embed(rightToLeft: true, override: .rightToLeft)
    default: assign(index)
    }
  }

  /// Rule X6: the character takes the current level, and the current
  /// override if there is one.
  private mutating func assign(_ index: Int) {
    levels[index] = current.level
    if let override = current.override {
      classes[index] = override
    }
  }

  /// The least odd (or even) level greater than the current one.
  private func nextLevel(rightToLeft: Bool) -> UInt8 {
    rightToLeft ? (current.level + 1) | 1 : (current.level + 2) & ~1
  }

  /// Rules X2 to X5.
  private mutating func embed(rightToLeft: Bool, override: BidiClass?) {
    let level = nextLevel(rightToLeft: rightToLeft)
    if level <= Self.maximumDepth, overflowIsolates == 0, overflowEmbeddings == 0 {
      stack.append(Status(level: level, override: override, isIsolate: false))
    } else if overflowIsolates == 0 {
      overflowEmbeddings += 1
    }
  }

  /// Rules X5a to X5c.
  private mutating func isolate(_ index: Int, rightToLeft: Bool) {
    assign(index)
    let level = nextLevel(rightToLeft: rightToLeft)
    if level <= Self.maximumDepth, overflowIsolates == 0, overflowEmbeddings == 0 {
      validIsolates += 1
      stack.append(Status(level: level, override: nil, isIsolate: true))
    } else {
      overflowIsolates += 1
    }
  }

  /// Rule X5c: an FSI acts as an RLI when the first strong character it
  /// isolates is right-to-left.
  private func firstStrongIsRightToLeft(after index: Int) -> Bool {
    let end = pairs.matchingPop[index] ?? originalClasses.count
    return pairs.firstStrongLevel(in: (index + 1)..<end, classes: originalClasses) == 1
  }

  /// Rule X6a.
  private mutating func popIsolate(_ index: Int) {
    if overflowIsolates > 0 {
      overflowIsolates -= 1
    } else if validIsolates > 0 {
      overflowEmbeddings = 0
      while !current.isIsolate {
        stack.removeLast()
      }
      stack.removeLast()
      validIsolates -= 1
    }
    assign(index)
  }

  /// Rule X7.
  private mutating func popEmbedding() {
    guard overflowIsolates == 0 else { return }

    if overflowEmbeddings > 0 {
      overflowEmbeddings -= 1
    } else if !current.isIsolate, stack.count >= 2 {
      stack.removeLast()
    }
  }
}
