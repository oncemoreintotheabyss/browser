import StyleOutput

extension StyleComputer {
  /// `transform`: "as specified, but with lengths made absolute" (CSS
  /// Transforms 1, section 8). Percentages stay, for the reference box.
  func transform(
    _ functions: [SpecifiedTransformFunction], in style: ComputedStyle
  ) -> [TransformFunction] {
    let context = lengths(of: style)
    return functions.map { function in
      switch function {
      case .matrix(let matrix): .matrix(matrix)
      case .rotate(let degrees): .rotate(degrees: degrees)
      case .scale(let horizontal, let vertical): .scale(horizontal: horizontal, vertical: vertical)
      case .skew(let horizontal, let vertical): .skew(horizontal: horizontal, vertical: vertical)
      case .translate(let horizontal, let vertical):
        .translate(
          horizontal: context.lengthPercentage(horizontal),
          vertical: context.lengthPercentage(vertical))
      }
    }
  }
}
