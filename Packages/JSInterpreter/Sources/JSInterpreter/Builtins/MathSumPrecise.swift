import JSHeap

/// Math.sumPrecise ( items ): the exact sum of an iterable of Numbers,
/// rounded once.
///
/// The Math.sumPrecise proposal: <https://tc39.es/proposal-math-sum/>
extension JSRuntime {
  static func mathSumPrecise(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let items = runtime.argument(call, 0)
    if items.isNullish {
      throw runtime.makeError(.typeError, "Math.sumPrecise needs an iterable")
    }
    var state = PreciseSumState.minusZero
    var sum = ExactSum()
    var count: Double = 0
    try runtime.forEachValue(of: items) { runtime, value throws(JSThrow) in
      count += 1
      if count >= 9_007_199_254_740_992 {
        throw runtime.makeError(.rangeError, "Math.sumPrecise has too many values")
      }
      guard let number = value.number else {
        throw runtime.makeError(.typeError, "Math.sumPrecise sums only Numbers")
      }
      state.add(number, to: &sum)
    }
    switch state {
    case .finite: return .number(sum.rounded)
    case .minusInfinity: return .number(-.infinity)
    case .minusZero: return .number(-0.0)
    case .notANumber: return .number(.nan)
    case .plusInfinity: return .number(.infinity)
    }
  }
}

/// What Math.sumPrecise has seen so far: only -0s, a finite sum, an
/// infinity, or NaN.
enum PreciseSumState {
  case finite
  case minusInfinity
  case minusZero
  case notANumber
  case plusInfinity

  mutating func add(_ number: Double, to sum: inout ExactSum) {
    if self == .notANumber { return }
    if number.isNaN {
      self = .notANumber
    } else if number == .infinity {
      self = self == .minusInfinity ? .notANumber : .plusInfinity
    } else if number == -.infinity {
      self = self == .plusInfinity ? .notANumber : .minusInfinity
    } else if !(number == 0 && number.sign == .minus), self == .minusZero || self == .finite {
      self = .finite
      sum.add(number)
    }
  }
}
