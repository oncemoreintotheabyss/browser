extension CalculationExpression: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case absolute = "abs"
    case clamp
    case hypot
    case invert
    case maximum = "max"
    case minimum = "min"
    case modulo = "mod"
    case negate
    case number
    case percent
    case product
    case remainder = "rem"
    case round
    case sign
    case sum
  }

  /// The arguments of `clamp()`, `round()`, `mod()`, and `rem()`.
  private enum ArgumentKeys: String, CodingKey {
    case max
    case min
    case step
    case strategy
    case value
  }

  /// Reads the form the type's documentation gives.
  public init(from decoder: any Decoder) throws {
    if let pixels = KeywordCoding.number(from: decoder) {
      self = .pixels(pixels)
      return
    }
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard container.allKeys.count == 1, let key = container.allKeys.first else {
      throw DecodingError.dataCorrupted(
        .init(codingPath: decoder.codingPath, debugDescription: "Not one math function"))
    }
    self = try Self.decode(key, from: container)
  }

  private static func decode(
    _ key: CodingKeys, from container: KeyedDecodingContainer<CodingKeys>
  ) throws -> Self {
    switch key {
    case .absolute: return .absolute(try container.decode(Self.self, forKey: key))
    case .hypot: return .hypot(try container.decode([Self].self, forKey: key))
    case .invert: return .invert(try container.decode(Self.self, forKey: key))
    case .maximum: return .maximum(try container.decode([Self].self, forKey: key))
    case .minimum: return .minimum(try container.decode([Self].self, forKey: key))
    case .negate: return .negate(try container.decode(Self.self, forKey: key))
    case .number: return .number(try container.decode(Double.self, forKey: key))
    case .percent: return .percentage(try container.decode(Double.self, forKey: key))
    case .product: return .product(try container.decode([Self].self, forKey: key))
    case .sign: return .sign(try container.decode(Self.self, forKey: key))
    case .sum: return .sum(try container.decode([Self].self, forKey: key))
    case .clamp, .modulo, .remainder, .round:
      return try decodeFunction(
        key,
        from: container.nestedContainer(
          keyedBy: ArgumentKeys.self, forKey: key))
    }
  }

  private static func decodeFunction(
    _ key: CodingKeys, from arguments: KeyedDecodingContainer<ArgumentKeys>
  ) throws -> Self {
    let value = try arguments.decode(Self.self, forKey: .value)
    switch key {
    case .clamp:
      return .clamp(
        minimum: try arguments.decodeIfPresent(Self.self, forKey: .min), value: value,
        maximum: try arguments.decodeIfPresent(Self.self, forKey: .max))
    case .modulo: return .modulo(value: value, step: try arguments.decode(Self.self, forKey: .step))
    case .remainder:
      return .remainder(value: value, step: try arguments.decode(Self.self, forKey: .step))
    default:
      return .round(
        try arguments.decode(RoundingStrategy.self, forKey: .strategy), value: value,
        step: try arguments.decode(Self.self, forKey: .step))
    }
  }

  /// Writes the form ``init(from:)`` reads.
  public func encode(to encoder: any Encoder) throws {
    if case .pixels(let pixels) = self {
      var container = encoder.singleValueContainer()
      try container.encode(pixels)
      return
    }
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case .pixels: break
    case .number(let value): try container.encode(value, forKey: .number)
    case .percentage(let value): try container.encode(value, forKey: .percent)
    case .sum(let nodes): try container.encode(nodes, forKey: .sum)
    case .product(let nodes): try container.encode(nodes, forKey: .product)
    case .negate(let node): try container.encode(node, forKey: .negate)
    case .invert(let node): try container.encode(node, forKey: .invert)
    case .minimum(let nodes): try container.encode(nodes, forKey: .minimum)
    case .maximum(let nodes): try container.encode(nodes, forKey: .maximum)
    case .hypot(let nodes): try container.encode(nodes, forKey: .hypot)
    case .absolute(let node): try container.encode(node, forKey: .absolute)
    case .sign(let node): try container.encode(node, forKey: .sign)
    case .clamp, .round, .modulo, .remainder: try encodeFunction(into: &container)
    }
  }

  private func encodeFunction(into container: inout KeyedEncodingContainer<CodingKeys>) throws {
    switch self {
    case .clamp(let minimum, let value, let maximum):
      var arguments = container.nestedContainer(keyedBy: ArgumentKeys.self, forKey: .clamp)
      try arguments.encodeIfPresent(minimum, forKey: .min)
      try arguments.encode(value, forKey: .value)
      try arguments.encodeIfPresent(maximum, forKey: .max)
    case .round(let strategy, let value, let step):
      var arguments = container.nestedContainer(keyedBy: ArgumentKeys.self, forKey: .round)
      try arguments.encode(strategy, forKey: .strategy)
      try arguments.encode(value, forKey: .value)
      try arguments.encode(step, forKey: .step)
    case .modulo(let value, let step), .remainder(let value, let step):
      let key: CodingKeys = if case .modulo = self { .modulo } else { .remainder }
      var arguments = container.nestedContainer(keyedBy: ArgumentKeys.self, forKey: key)
      try arguments.encode(value, forKey: .value)
      try arguments.encode(step, forKey: .step)
    default:
      break
    }
  }
}
