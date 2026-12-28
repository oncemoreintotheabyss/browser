/// `offset-distance`: `<length-percentage>`, initially 0, not inherited;
/// how far along its `offset-path` a box is:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-distance).
/// Nothing moves boxes yet, and `StyleOutput` does not carry it.
enum OffsetDistanceProperty {
  static let property = UncarriedProperty(name: "offset-distance", isInherited: false)

  static let definition = PropertyDefinition.uncarried(property, ValueGrammar.lengthPercentage)
}
