import JSBytecode
import JSHeap
import JSNumerics

/// The second dispatch: values and operators.
extension JSRuntime {
  mutating func executeOther(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .loadNull(let destination): set(destination, state, .null)
    case .loadEmpty(let destination): set(destination, state, .empty)
    case .loadNewTarget(let destination):
      set(destination, state, frames[frames.count - 1].newTarget)
    case .loadClosureEnvironment(let destination):
      set(destination, state, closureEnvironment(of: value(.callee, state)))
    case .multiply(let destination, let left, let right):
      try arithmetic(.multiply, destination, left, right, state)
    case .divide(let destination, let left, let right):
      try arithmetic(.divide, destination, left, right, state)
    case .remainder(let destination, let left, let right):
      try arithmetic(.remainder, destination, left, right, state)
    case .exponentiate(let destination, let left, let right):
      try arithmetic(.exponentiate, destination, left, right, state)
    case .leftShift(let destination, let left, let right):
      try arithmetic(.leftShift, destination, left, right, state)
    case .signedRightShift(let destination, let left, let right):
      try arithmetic(.signedRightShift, destination, left, right, state)
    case .unsignedRightShift(let destination, let left, let right):
      try arithmetic(.unsignedRightShift, destination, left, right, state)
    case .bitwiseAnd(let destination, let left, let right):
      try arithmetic(.bitwiseAnd, destination, left, right, state)
    case .bitwiseOr(let destination, let left, let right):
      try arithmetic(.bitwiseOr, destination, left, right, state)
    case .bitwiseXor(let destination, let left, let right):
      try arithmetic(.bitwiseXor, destination, left, right, state)
    case .equal(let destination, let left, let right):
      set(destination, state, .boolean(try isLooselyEqual(value(left, state), value(right, state))))
    case .notEqual(let destination, let left, let right):
      set(
        destination, state, .boolean(!(try isLooselyEqual(value(left, state), value(right, state))))
      )
    case .strictNotEqual(let destination, let left, let right):
      set(
        destination, state, .boolean(!heap.isStrictlyEqual(value(left, state), value(right, state)))
      )
    case .lessThanOrEqual(let destination, let left, let right):
      set(
        destination, state, try compare(value(left, state), value(right, state), .lessThanOrEqual))
    case .greaterThan(let destination, let left, let right):
      set(destination, state, try compare(value(left, state), value(right, state), .greaterThan))
    case .greaterThanOrEqual(let destination, let left, let right):
      set(
        destination, state,
        try compare(value(left, state), value(right, state), .greaterThanOrEqual))
    default: try executeUnary(instruction, &state)
    }
  }

  private mutating func executeUnary(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .loadBoolean(let destination, let boolean): set(destination, state, .boolean(boolean))
    case .checkInitialized(let register, let name): try checkInitialized(register, name, state)
    case .getImport(let register, let name): try getImport(register, name, state)
    case .instanceOf(let destination, let left, let right):
      set(destination, state, .boolean(try instanceOf(value(left, state), value(right, state))))
    case .hasProperty(let destination, let key, let object):
      set(
        destination, state,
        .boolean(try hasPropertyOperator(value(key, state), value(object, state))))
    case .negate(let destination, let source):
      set(destination, state, try negate(value(source, state)))
    case .bitwiseNot(let destination, let source):
      set(destination, state, try bitwiseNot(value(source, state)))
    case .logicalNot(let destination, let source):
      set(destination, state, .boolean(!toBoolean(value(source, state))))
    case .typeOf(let destination, let source):
      set(destination, state, .string(typeOfString(value(source, state))))
    case .toNumeric(let destination, let source):
      set(destination, state, try toNumeric(value(source, state)))
    case .toNumber(let destination, let source):
      set(destination, state, .number(try toNumber(value(source, state))))
    case .decrement(let destination, let source):
      set(destination, state, try increment(value(source, state), by: -1))
    case .toPropertyKey(let destination, let source):
      set(destination, state, keyValue(try toPropertyKey(value(source, state))))
    case .toReferenceKey(let destination, let key, let base):
      set(destination, state, try referenceKey(value(key, state), base: value(base, state)))
    case .toString(let destination, let source):
      set(destination, state, .string(try toString(value(source, state))))
    case .toObject(let destination, let source):
      set(destination, state, .object(try toObject(value(source, state))))
    case .jumpIfNullish(let source, let label):
      if value(source, state).isNullish { try jump(to: label, &state) }
    case .jumpIfNotNullish(let source, let label):
      if !value(source, state).isNullish { try jump(to: label, &state) }
    case .jumpIfUndefined(let source, let label):
      if value(source, state).isUndefined { try jump(to: label, &state) }
    case .jumpIfNotUndefined(let source, let label):
      if !value(source, state).isUndefined { try jump(to: label, &state) }
    case .throw(let source): throw JSThrow(value(source, state))
    case .throwConstantAssignment(let name):
      throw makeError(.typeError, "Assignment to constant variable '\(nameText(name, state))'")
    case .nop: break
    default: try executeStructure(instruction, &state)
    }
  }

  func nameText(_ name: NameIndex, _ state: ExecutionState) -> String {
    String(decoding: codes[state.codeID].block.names[Int(name.index)], as: UTF16.self)
  }

  func key(_ name: NameIndex, _ state: ExecutionState) -> PropertyKey {
    state.code.names[Int(name.index)]
  }
}
