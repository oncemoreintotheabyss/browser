/// `offset-distance`: `<length-percentage>`, initially 0, not inherited;
/// how far along its `offset-path` a box is:
/// [Motion Path 1](https://drafts.csswg.org/motion-1/#propdef-offset-distance).
/// Nothing moves boxes yet.
enum OffsetDistanceProperty {
  static let definition = PropertyDefinition.longhand(
    .offsetDistance, ValueGrammar.lengthPercentage)
}
