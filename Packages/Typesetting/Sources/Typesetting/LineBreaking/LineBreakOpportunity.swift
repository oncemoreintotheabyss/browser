/// What the line breaking rules say about one position between two
/// characters.
enum LineBreakOpportunity: UInt8, Sendable, Hashable {
  /// `×`: a line must not break here.
  case prohibited

  /// `÷`: a line may break here.
  case allowed

  /// `!`: a line must break here.
  case mandatory
}
