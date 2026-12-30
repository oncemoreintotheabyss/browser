/// A value with lengths in it that `zoom` scales.
protocol LengthScalable {
  /// The value with its lengths multiplied by `factor`.
  func scaled(by factor: Double) -> Self
}

extension Array: LengthScalable where Element: LengthScalable {
  func scaled(by factor: Double) -> Self { map { $0.scaled(by: factor) } }
}

/// A property that is a `Double` is scaled only when it is a length.
extension Double: LengthScalable {
  func scaled(by factor: Double) -> Self { self * factor }
}
