import JSBytecode
import JSHeap

/// The run loop. The most frequent instructions are dispatched here; the
/// rest fall through to `executeOther`, which keeps every switch within the
/// lint limit at the cost of a second dispatch for the rarer ones.
extension JSRuntime {
  /// Runs the top frame, and every frame it calls, until it returns.
  mutating func run() throws(JSThrow) -> JSValue {
    var state = loadState()
    while true {
      do {
        return try execute(&state)
      } catch {
        completeStackTrace(of: error.value, state)
        try unwind(error, &state)
      }
    }
  }

  private mutating func execute(_ state: inout ExecutionState) throws(JSThrow) -> JSValue {
    while true {
      let instruction = state.instructions[state.next]
      state.next += 1
      switch instruction {
      case .move(let destination, let source): set(destination, state, value(source, state))
      case .loadConstant(let destination, let index):
        set(destination, state, state.code.constants[Int(index.index)])
      case .loadInteger(let destination, let integer):
        set(destination, state, .number(Double(integer)))
      case .loadUndefined(let destination): set(destination, state, .undefined)
      case .add(let destination, let left, let right):
        set(destination, state, try add(value(left, state), value(right, state)))
      case .subtract(let destination, let left, let right):
        set(destination, state, try subtract(value(left, state), value(right, state)))
      case .lessThan(let destination, let left, let right):
        set(destination, state, try lessThan(value(left, state), value(right, state)))
      case .strictEqual(let destination, let left, let right):
        set(destination, state, strictlyEqual(left, right, state))
      case .increment(let destination, let source):
        set(destination, state, try increment(value(source, state), by: 1))
      case .jump(let label): try jump(to: label, &state)
      case .jumpIfTrue(let condition, let label):
        if toBoolean(value(condition, state)) { try jump(to: label, &state) }
      case .jumpIfFalse(let condition, let label):
        if !toBoolean(value(condition, state)) { try jump(to: label, &state) }
      case .getProperty(let destination, let object, let name):
        set(destination, state, try getProperty(value(object, state), name, state))
      case .setProperty(let object, let name, let source):
        try setProperty(value(object, state), name, value(source, state), state)
      case .getIndexed(let destination, let object, let key):
        set(destination, state, try getIndexed(value(object, state), value(key, state)))
      case .setIndexed(let object, let key, let source):
        try setIndexed(value(object, state), value(key, state), value(source, state), state)
      case .getSlot(let destination, let environment, let hops, let slot):
        set(destination, state, slotValue(value(environment, state), hops: hops, slot: slot))
      case .setSlot(let environment, let hops, let slot, let source):
        setSlotValue(value(environment, state), hops: hops, slot: slot, value(source, state))
      case .getGlobal(let destination, let name):
        set(destination, state, try getGlobal(name, state, orUndefined: false))
      case .call(let destination, let first, let count):
        try call(destination, first, Int(count), &state)
      case .return(let result):
        if let value = try returnFromFrame(value(result, state), &state) { return value }
      case .generatorStart, .yield, .yieldDelegate:
        if let value = try executeGenerator(instruction, &state) { return value }
      case .asyncFunctionStart, .await, .asyncFunctionResolve, .asyncFunctionReject:
        if let value = try executeAsyncFunction(instruction, &state) { return value }
      default: try executeOther(instruction, &state)
      }
    }
  }

  /// IsStrictlyEqual of two registers.
  @inline(__always)
  func strictlyEqual(_ left: Register, _ right: Register, _ state: ExecutionState) -> JSValue {
    .boolean(heap.isStrictlyEqual(value(left, state), value(right, state)))
  }

  /// A jump; a jump backwards is a loop's back edge, and a safepoint.
  @inline(__always)
  mutating func jump(to label: Label, _ state: inout ExecutionState) throws(JSThrow) {
    let target = Int(label.position)
    if target < state.next { try safepoint() }
    state.next = target
  }

  /// Where the collector may run and a runaway script is stopped. Every
  /// live value is in a register here.
  mutating func safepoint() throws(JSThrow) {
    heap.collectGarbageIfDue()
    guard let stepLimit else { return }
    stepsTaken += 1
    if stepsTaken > stepLimit {
      isInterrupted = true
      throw JSThrow(.string(heap.makeString("The script ran past its step limit")))
    }
  }

  /// Counts one iteration of a loop in a built-in toward the step limit,
  /// so a built-in over a huge array-like stops the way a script's loop
  /// does. Not a safepoint: the built-in may hold unrooted values.
  mutating func countStep() throws(JSThrow) {
    guard let stepLimit else { return }
    stepsTaken += 1
    if stepsTaken > stepLimit {
      isInterrupted = true
      throw JSThrow(.string(heap.makeString("The script ran past its step limit")))
    }
  }

  /// Finds the handler for an exception: in the running frame, or in a
  /// caller's, popping the frames in between. Rethrows when it reaches the
  /// frame this run loop started with.
  mutating func unwind(_ error: JSThrow, _ state: inout ExecutionState) throws(JSThrow) {
    while true {
      let position = UInt32(state.next - 1)
      if !isInterrupted,
        let handler = codes[state.codeID].block.handlers.first(where: {
          $0.start <= position && position < $0.end
        })
      {
        heap[register: state.base + Int(handler.register.index)] = error.value
        state.next = Int(handler.handler.position)
        return
      }
      let frame = frames.removeLast()
      heap.truncateRegisters(to: frame.restoreHeight)
      if frame.returnRegister == nil { throw error }
      state = loadState()
    }
  }
}
