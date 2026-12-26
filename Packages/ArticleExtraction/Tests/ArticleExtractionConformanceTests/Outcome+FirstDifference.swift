import ConformanceRunner

extension Outcome {
  /// Passes when the lists are the same, and otherwise fails showing where they first differ,
  /// since either can be a whole article long.
  static func comparingFirstDifference(expected: [String], actual: [String]) -> Outcome {
    guard expected != actual else { return .pass }
    let start = zip(expected, actual).prefix { $0 == $1 }.count
    func excerpt(_ list: [String]) -> String {
      let shown = list.dropFirst(start).prefix(12).joined(separator: " ")
      return "\(start) of \(list.count): \(shown)"
    }
    return .fail(expected: excerpt(expected), actual: excerpt(actual))
  }
}
