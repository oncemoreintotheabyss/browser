/// The computed value of `scroll-snap-align`: where a box's snap area lines
/// up with its scroll container's snapport, in the block axis and the
/// inline axis. Nothing snaps yet.
///
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-snap-align)
///
/// In JSON: `[block, inline]`, each an ``Alignment`` keyword.
public struct ScrollSnapAlign: Sendable, Hashable {
  public var block: Alignment
  public var inline: Alignment

  /// `none`: the initial value.
  public static let none = Self(block: .none, inline: .none)

  public init(block: Alignment, inline: Alignment) {
    self.block = block
    self.inline = inline
  }

  /// One axis's alignment. Each raw value is the CSS keyword.
  public enum Alignment: String, Sendable, Hashable, Codable, CaseIterable {
    case center
    case end
    case none
    case start
  }
}

extension ScrollSnapAlign: Codable {
  public init(from decoder: any Decoder) throws {
    let pair = try PairCoding.decode(Alignment.self, from: decoder)
    self.init(block: pair.first, inline: pair.second)
  }

  public func encode(to encoder: any Encoder) throws {
    try PairCoding.encode(block, inline, to: encoder)
  }
}
