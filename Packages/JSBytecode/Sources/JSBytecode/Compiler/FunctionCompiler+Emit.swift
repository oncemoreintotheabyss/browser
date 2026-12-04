import JSParser

/// Writing instructions, labels, registers, and table entries.
extension FunctionCompiler {
  /// The position the next instruction will have.
  var here: Label { Label(UInt32(code.instructions.count)) }

  mutating func emit(_ instruction: Instruction) {
    code.instructions.append(instruction)
  }

  /// Records that the instructions from here on come from `node`.
  mutating func noteLocation(of node: JSNodeID) {
    let location = unit.lines.location(of: Int(tree[node].range.start))
    code.lineTable.add(instruction: UInt32(code.instructions.count), location: location)
  }

  /// Emits a jump whose target is not known yet; `bind` sets it.
  mutating func emitJump(_ make: (Label) -> Instruction) -> Int {
    emit(make(Label(UInt32.max)))
    return code.instructions.count - 1
  }

  /// Points the jumps emitted at `positions` to `label`.
  mutating func bind(_ positions: [Int], to label: Label) {
    for position in positions { bind(position, to: label) }
  }

  mutating func bind(_ position: Int, to label: Label) {
    code.instructions[position] =
      switch code.instructions[position] {
      case .jump: .jump(label)
      case .jumpIfTrue(let value, _): .jumpIfTrue(value, label)
      case .jumpIfFalse(let value, _): .jumpIfFalse(value, label)
      case .jumpIfNullish(let value, _): .jumpIfNullish(value, label)
      case .jumpIfNotNullish(let value, _): .jumpIfNotNullish(value, label)
      case .jumpIfUndefined(let value, _): .jumpIfUndefined(value, label)
      case .jumpIfNotUndefined(let value, _): .jumpIfNotUndefined(value, label)
      case .iteratorStep(let destination, let record, _): .iteratorStep(destination, record, label)
      case .forInNext(let destination, let state, _): .forInNext(destination, state, label)
      case let other: other
      }
  }

  // MARK: Registers

  /// A fresh register above every one in use.
  mutating func allocate() -> Register {
    let register = Register(nextRegister)
    nextRegister += 1
    code.registerCount = max(code.registerCount, Int(nextRegister))
    return register
  }

  /// `count` consecutive fresh registers; returns the first.
  mutating func allocate(_ count: Int) -> Register {
    let first = Register(nextRegister)
    for _ in 0..<count { _ = allocate() }
    return first
  }

  /// Frees every register allocated since `mark` was `nextRegister`.
  mutating func release(to mark: UInt16) {
    nextRegister = mark
  }

  // MARK: Tables

  mutating func constant(_ constant: Constant) -> ConstantIndex {
    if let index = constantIndices[constant] { return ConstantIndex(index) }
    code.constants.append(constant)
    let index = UInt32(code.constants.count - 1)
    constantIndices[constant] = index
    return ConstantIndex(index)
  }

  mutating func name(_ units: [UInt16]) -> NameIndex {
    if let index = nameIndices[units] { return NameIndex(index) }
    code.names.append(units)
    let index = UInt32(code.names.count - 1)
    nameIndices[units] = index
    return NameIndex(index)
  }

  mutating func name(_ nameID: JSNameID) -> NameIndex {
    name(Array(tree.name(nameID).utf16))
  }

  /// The name of an `identifier` node.
  mutating func name(ofIdentifier node: JSNodeID) -> NameIndex {
    guard case .identifier(let nameID) = tree[node].kind else { return name([]) }
    return name(nameID)
  }

  mutating func loadString(_ units: [UInt16], into destination: Register) {
    emit(.loadConstant(destination, constant(.string(units))))
  }

  mutating func loadNumber(_ number: Double, into destination: Register) {
    if number == number.rounded(), abs(number) < 1e9, !(number == 0 && number.sign == .minus) {
      emit(.loadInteger(destination, Int32(number)))
    } else {
      emit(.loadConstant(destination, constant(.number(number))))
    }
  }
}
