import JSBytecode
import JSHeap

/// A derived constructor's `this` binding, shared with the arrow functions
/// and direct eval code inside it that use `this` (GetThisEnvironment finds
/// the constructor's function environment from any of them).
///
/// The binding is a cell of two slots, `this` (empty until `super()`) and
/// the constructor, made the first time such code is made, in the
/// constructor's `thisCellRegister`; the code is made with the cell as its
/// lexical `this`. Every frame still reads `this` from its register 1, so
/// `super()` in any of them writes the cell and register 1 of every frame
/// on the stack that shares it.
extension JSRuntime {
  static let thisCellThisSlot = 0
  static let thisCellConstructorSlot = 1

  /// The running code's this cell: the constructor's, made now if it has
  /// none yet, or the one an arrow function or eval code was made with.
  /// Nil for any other code.
  mutating func makeThisCell(_ state: ExecutionState) -> JSObject? {
    guard let register = codes[state.codeID].block.thisCellRegister else {
      return sharedThisCell(codeID: state.codeID, base: state.base)
    }
    if let cell = value(register, state).object { return cell }
    let cell = heap.makeEnvironment(parent: nil, slotCount: 2)
    heap.setEnvironmentSlot(Self.thisCellThisSlot, of: cell, to: value(.this, state))
    heap.setEnvironmentSlot(Self.thisCellConstructorSlot, of: cell, to: value(.callee, state))
    set(register, state, .object(cell))
    return cell
  }

  /// The this cell of a frame on the stack, if it has one, without making
  /// one.
  func thisCell(of frame: Frame) -> JSObject? {
    if let register = codes[frame.codeID].block.thisCellRegister {
      return heap[register: frame.base + Int(register.index)].object
    }
    return sharedThisCell(codeID: frame.codeID, base: frame.base)
  }

  /// The cell an arrow function's or eval code's frame shares, through its
  /// callee.
  func sharedThisCell(codeID: Int, base: Int) -> JSObject? {
    guard codes[codeID].sharesThis,
      case .function(let slots) = heap.callableSlots(of: heap[register: base])
    else { return nil }
    return slots.lexicalThis.object
  }

  /// The lexical `this` an arrow function or eval code is made with: the
  /// running code's this cell when the code shares it, else its `this`.
  mutating func lexicalThis(forCode codeID: Int, _ state: ExecutionState) -> JSValue {
    if codes[codeID].sharesThis, let cell = makeThisCell(state) { return .object(cell) }
    return value(.this, state)
  }

  /// The `this` held in a cell.
  func thisValue(in cell: JSObject) -> JSValue {
    heap.environmentSlot(Self.thisCellThisSlot, of: cell)
  }

  /// BindThisValue on a shared binding: the cell, and every frame on the
  /// stack that reads it.
  ///
  /// ECMA-262 section 9.1.1.3.1: <https://tc39.es/ecma262/#sec-bindthisvalue>
  mutating func bindThis(_ this: JSValue, in cell: JSObject) {
    heap.setEnvironmentSlot(Self.thisCellThisSlot, of: cell, to: this)
    for frame in frames where thisCell(of: frame) == cell {
      heap[register: frame.base + 1] = this
    }
  }
}
