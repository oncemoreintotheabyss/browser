extension BaselineShift: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let length) = self { .length(length.scaled(by: factor)) } else { self }
  }
}

extension BorderSpacing: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(horizontal: horizontal * factor, vertical: vertical * factor)
  }
}

extension CalculationExpression: LengthScalable {
  func scaled(by factor: Double) -> Self {
    func scaled(_ node: Self) -> Self { node.scaled(by: factor) }
    switch self {
    case .number, .percentage: return self
    case .pixels(let pixels): return .pixels(pixels * factor)
    case .sum(let nodes): return .sum(nodes.map(scaled))
    case .product(let nodes): return .product(nodes.map(scaled))
    case .negate(let node): return .negate(scaled(node))
    case .invert(let node): return .invert(scaled(node))
    case .minimum(let nodes): return .minimum(nodes.map(scaled))
    case .maximum(let nodes): return .maximum(nodes.map(scaled))
    case .clamp(let minimum, let value, let maximum):
      return .clamp(
        minimum: minimum.map(scaled), value: scaled(value), maximum: maximum.map(scaled))
    case .round(let strategy, let value, let step):
      return .round(strategy, value: scaled(value), step: scaled(step))
    case .modulo(let value, let step): return .modulo(value: scaled(value), step: scaled(step))
    case .remainder(let value, let step):
      return .remainder(value: scaled(value), step: scaled(step))
    case .hypot(let nodes): return .hypot(nodes.map(scaled))
    case .absolute(let node): return .absolute(scaled(node))
    case .sign(let node): return .sign(scaled(node))
    }
  }
}

extension Gap: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .lengthPercentage(let value): .lengthPercentage(value.scaled(by: factor))
    case .normal: self
    }
  }
}

extension LengthPercentage: LengthScalable {
  func scaled(by factor: Double) -> Self {
    switch self {
    case .calculation(let pixels, let percent):
      .calculation(pixels: pixels * factor, percent: percent)
    case .expression(let expression): .expression(expression.scaled(by: factor))
    case .length(let pixels): .length(pixels: pixels * factor)
    case .percentage: self
    }
  }
}

extension LengthPercentageOrAuto: LengthScalable {
  func scaled(by factor: Double) -> Self {
    lengthPercentage.map { .lengthPercentage($0.scaled(by: factor)) } ?? self
  }
}

extension LineHeight: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let pixels) = self { .length(pixels: pixels * factor) } else { self }
  }
}

extension MaximumSize: LengthScalable {
  func scaled(by factor: Double) -> Self {
    lengthPercentage.map { .lengthPercentage($0.scaled(by: factor)) } ?? self
  }
}

extension PreferredSize: LengthScalable {
  func scaled(by factor: Double) -> Self {
    lengthPercentage.map { .lengthPercentage($0.scaled(by: factor)) } ?? self
  }
}

extension FlexBasis: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .size(let size) = self { .size(size.scaled(by: factor)) } else { self }
  }
}

extension TabSize: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let pixels) = self { .length(pixels: pixels * factor) } else { self }
  }
}

extension TextDecorationThickness: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let pixels) = self { .length(pixels * factor) } else { self }
  }
}

extension TextIndent: LengthScalable {
  func scaled(by factor: Double) -> Self {
    Self(amount.scaled(by: factor), isEachLine: isEachLine, isHanging: isHanging)
  }
}

extension TextUnderlineOffset: LengthScalable {
  func scaled(by factor: Double) -> Self {
    if case .length(let pixels) = self { .length(pixels * factor) } else { self }
  }
}
