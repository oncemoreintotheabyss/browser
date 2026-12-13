import Selectors

/// The local-name buckets of a selector whose subject needs `:heading` or
/// `:heading()` and nothing else a bucket can key on: only `h1` to `h6`
/// have a heading level, so the rule is filed under each of them rather
/// than tried against every element.
enum HeadingBuckets {
  static let localNames = ["h1", "h2", "h3", "h4", "h5", "h6"]

  static func localNames(of selector: ComplexSelector) -> [String]? {
    let subject = selector.compounds[selector.compounds.count - 1]
    let needsHeading = subject.subclassSelectors.contains {
      if case .pseudoClass(.heading) = $0 { return true }
      return false
    }
    return needsHeading ? localNames : nil
  }
}
