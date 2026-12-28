/// A longhand Style parses and cascades but `StyleOutput` does not carry
/// yet: a declaration of it is kept, as a known property's is, and its
/// value goes no further than the cascade until `StyleOutput` has a place
/// for it.
///
/// Each spec unit that has such properties names them where it parses
/// them, so no list of them all needs to change when one is added.
public struct UncarriedProperty: Sendable, Hashable {
  /// The property's CSS name.
  public let name: String
  /// Whether the property inherits when nothing sets it.
  let isInherited: Bool
}
