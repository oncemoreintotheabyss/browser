/// An element's computed values of the properties Style keeps for itself,
/// which `ComputedStyle` does not carry: what `StyledDocument` keeps of
/// them for `getComputedStyle()`.
struct OwnPropertyValues: Sendable, Hashable {
  var colorScheme = ColorSchemeValue.normal
  var content = GeneratedContent.normal

  /// Whether both are `normal`, so there is nothing to keep.
  var isNormal: Bool { self == Self() }
}
