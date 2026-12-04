/// The named groups of a pattern, and where each sits among the alternatives, for the early error
/// on duplicate names (22.2.1.1, Pattern, and 22.2.1.4 MightBothParticipate).
///
/// A group's place is the list of alternatives that contain it, outermost first, each named by
/// its disjunction and its position there. Two groups can both participate in a match unless some
/// disjunction has them in different alternatives: the first place where their lists differ is
/// then the same disjunction with two different alternatives.
struct NamedGroupTable {
  /// One step of a group's place: alternative `alternative` of disjunction `disjunction`.
  struct Step: Hashable {
    var disjunction: Int
    var alternative: Int
  }

  /// The place of each group with a given name.
  private var places: [String: [[Step]]] = [:]

  /// The group numbers with a given name, in order.
  private(set) var indices: [String: [Int]] = [:]

  /// Whether some group has this name.
  func contains(_ name: String) -> Bool {
    places[name] != nil
  }

  /// Adds group `index` named `name` at `place`. Returns false if an earlier group of that name
  /// might participate in the same match.
  mutating func add(name: String, index: Int, place: [Step]) -> Bool {
    let earlier = places[name, default: []]
    guard earlier.allSatisfy({ Self.areExclusive($0, place) }) else { return false }
    places[name] = earlier + [place]
    indices[name, default: []].append(index)
    return true
  }

  private static func areExclusive(_ first: [Step], _ second: [Step]) -> Bool {
    for (step, other) in zip(first, second) where step != other {
      return step.disjunction == other.disjunction
    }
    return false
  }
}
