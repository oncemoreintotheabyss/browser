/// The counter properties: what an element does to CSS counters, each a
/// list, empty for `none`. None of them inherit. Style resolves counters
/// into generated text itself; they are here for `getComputedStyle()`.
struct CounterGroup: Hashable, Sendable {
  var counterIncrement: [CounterChange] = []
  var counterReset: [CounterChange] = []
  var counterSet: [CounterChange] = []

  init() {}

  init(from container: KeyedDecodingContainer<StyleProperty>) throws {
    counterIncrement = try container.value(of: .counterIncrement, default: counterIncrement)
    counterReset = try container.value(of: .counterReset, default: counterReset)
    counterSet = try container.value(of: .counterSet, default: counterSet)
  }

  func encode(to container: inout KeyedEncodingContainer<StyleProperty>) throws {
    let initial = Self()
    try container.encode(
      counterIncrement, as: .counterIncrement, unless: initial.counterIncrement)
    try container.encode(counterReset, as: .counterReset, unless: initial.counterReset)
    try container.encode(counterSet, as: .counterSet, unless: initial.counterSet)
  }
}

extension ComputedStyle {
  /// `counter-increment`, empty for `none`. Initial value: `none`.
  public var counterIncrement: [CounterChange] {
    get { counters.value.counterIncrement }
    set { counters.value.counterIncrement = newValue }
  }

  /// `counter-reset`, empty for `none`. Initial value: `none`.
  public var counterReset: [CounterChange] {
    get { counters.value.counterReset }
    set { counters.value.counterReset = newValue }
  }

  /// `counter-set`, empty for `none`. Initial value: `none`.
  public var counterSet: [CounterChange] {
    get { counters.value.counterSet }
    set { counters.value.counterSet = newValue }
  }
}
