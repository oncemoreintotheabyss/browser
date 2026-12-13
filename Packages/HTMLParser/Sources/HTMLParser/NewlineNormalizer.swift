/// Collects the input stream's code points, replacing every CR LF pair and every lone CR with
/// LF.
///
/// https://html.spec.whatwg.org/multipage/parsing.html#preprocessing-the-input-stream
struct NewlineNormalizer {
  private(set) var scalars = ContiguousArray<Unicode.Scalar>()
  private var isAfterCarriageReturn = false

  init(capacity: Int) {
    scalars.reserveCapacity(capacity)
  }

  mutating func append(_ scalar: Unicode.Scalar) {
    let isLineFeedOfPair = isAfterCarriageReturn && scalar == "\n"
    isAfterCarriageReturn = scalar == "\r"
    if isLineFeedOfPair { return }
    scalars.append(isAfterCarriageReturn ? "\n" : scalar)
  }
}
