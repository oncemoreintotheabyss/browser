/// A register of the frame running the code: an index into its window of
/// the register file.
///
/// Every frame starts with the same three: the callee, `this`, and then the
/// arguments, one register each, as the caller wrote them. Locals and
/// temporaries follow.
public struct Register: Hashable, Sendable, Comparable, CustomStringConvertible {
  public let index: UInt16

  public init(_ index: UInt16) {
    self.index = index
  }

  /// The function being run.
  public static let callee = Self(0)
  /// The `this` value: for an arrow function, the one it captured.
  public static let this = Self(1)
  /// The first argument.
  public static let firstArgument = Self(2)

  public static func < (left: Self, right: Self) -> Bool { left.index < right.index }

  public func advanced(by offset: Int) -> Self { Self(UInt16(Int(index) + offset)) }

  public var description: String { "r\(index)" }
}

/// The position of an instruction in its code: the target of a jump.
public struct Label: Hashable, Sendable, CustomStringConvertible {
  public var position: UInt32

  public init(_ position: UInt32) {
    self.position = position
  }

  public var description: String { "@\(position)" }
}

/// An index into a code's `constants`.
public struct ConstantIndex: Hashable, Sendable, CustomStringConvertible {
  public let index: UInt32

  public init(_ index: UInt32) {
    self.index = index
  }

  public var description: String { "c\(index)" }
}

/// An index into a code's `names`: an identifier or a property name.
public struct NameIndex: Hashable, Sendable, CustomStringConvertible {
  public let index: UInt32

  public init(_ index: UInt32) {
    self.index = index
  }

  public var description: String { "n\(index)" }
}

/// An index into a code's `functions`: the code of a function it makes.
public struct FunctionIndex: Hashable, Sendable, CustomStringConvertible {
  public let index: UInt32

  public init(_ index: UInt32) {
    self.index = index
  }

  public var description: String { "f\(index)" }
}

/// A value known when the code is compiled.
public enum Constant: Hashable, Sendable {
  case number(Double)
  /// UTF-16 code units, which may include lone surrogates.
  case string([UInt16])
  /// A BigInt literal's value: its digits in `radix` (2, 8, 10, or 16),
  /// without the radix prefix, numeric separators, or the `n`.
  case bigInt(digits: String, radix: Int)
}

/// An index into a code's `directEvalSites`.
public struct DirectEvalSiteIndex: Hashable, Sendable, CustomStringConvertible {
  public let index: UInt16

  public init(_ index: UInt16) {
    self.index = index
  }

  public var description: String { "e\(index)" }
}
