/// An `@keyframes` rule: CSS Animations 1, section 3. Animations find it by
/// `name`; when several rules share a name, the cascade decides which one
/// an animation uses (section 3, and CSS Cascading and Inheritance 5,
/// section 6.4.3, for layers).
public struct KeyframesRule: Sendable, Hashable {
  /// The `<keyframes-name>`, compared case-sensitively.
  public var name: String

  /// The keyframe rules in order of appearance, each with the offsets its
  /// keyframe selector names.
  public var keyframes: [Keyframe]

  /// The cascade layer, or nil for unlayered.
  public var layer: LayerName?

  /// The `@media` conditions the rule is nested in; all must match.
  public var conditions: [MediaQueryList]

  public init(
    name: String,
    keyframes: [Keyframe],
    layer: LayerName? = nil,
    conditions: [MediaQueryList] = []
  ) {
    self.name = name
    self.keyframes = keyframes
    self.layer = layer
    self.conditions = conditions
  }
}

/// One keyframe rule of an `@keyframes` rule (CSS Animations 1, section
/// 3.1).
public struct Keyframe: Sendable, Hashable {
  /// The offsets of the keyframe selector, from 0 (`from`, `0%`) to 1
  /// (`to`, `100%`), in the order written.
  public var offsets: [Double]

  /// The declarations, without `!important` ones and without the animation
  /// properties, which a keyframe ignores.
  public var declarations: [PropertyDeclaration]

  public init(offsets: [Double], declarations: [PropertyDeclaration]) {
    self.offsets = offsets
    self.declarations = declarations
  }
}
