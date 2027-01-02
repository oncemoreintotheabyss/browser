import StyleOutput

extension StyleComputer {
  /// `transform` or `transform-origin`.
  func computeTransform(_ value: SpecifiedValue, in style: inout ComputedStyle) {
    switch value {
    case .list(let parts):
      style.update(\.transformOrigin, to: transformOrigin(parts, in: style))
    case .transform(let functions):
      style.update(\.transform, to: transform(functions, in: style))
    default: break
    }
  }

  /// `transform`: "as specified, but with lengths made absolute" (CSS
  /// Transforms 1, section 8). Percentages stay, for the reference box.
  private func transform(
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

  /// `transform-origin`: its position computed as `background-position`'s is,
  /// and its depth an absolute length.
  private func transformOrigin(
    _ parts: [SpecifiedValue], in style: ComputedStyle
  ) -> TransformOrigin {
    guard parts.count == 2, case .backgroundLayers(let layers) = parts[0],
      case .position(let horizontal, let vertical) = layers.first,
      case .length(let depth) = parts[1]
    else { return .center }
    let context = lengths(of: style)
    return TransformOrigin(
      horizontal: Self.offset(horizontal, context), vertical: Self.offset(vertical, context),
      depth: context.pixels(depth))
  }
}
