import JSBytecode
import JSHeap

/// [[GeneratorState]].
enum GeneratorState: Double {
  case suspendedStart = 0
  case suspendedYield = 1
  case executing = 2
  case completed = 3
  /// An async generator settling the requests left after its body ended.
  case drainingQueue = 4
}

/// How a generator is resumed: GeneratorResume and GeneratorResumeAbrupt.
enum GeneratorResumption: Double {
  case next = 0
  case `throw` = 1
  case `return` = 2
}

/// Where each part of a generator's suspended frame is in its internal
/// slots of kind `generator`.
enum GeneratorSlot: Int, CaseIterable {
  /// [[GeneratorState]], a `GeneratorState` raw value.
  case state
  /// The code the frame runs, as a number.
  case code
  /// The position it resumes at, as a number.
  case position
  /// The register a resumption's value goes to, as a number; -1 before the
  /// first `yield`.
  case resume
  /// The saved registers, in an environment cell; undefined until the
  /// frame first suspends.
  case registers
  /// Whether the last yield was `yield*` handing back its inner iterator's
  /// result object as it is.
  case yieldsResult
  /// An async function's promise; undefined in a generator.
  case promise
}

/// Generators: a generator's frame is saved in its internal slots while
/// suspended (its registers in an environment cell, its code and position
/// as numbers), and each resumption runs the frame again in a run loop of
/// its own.
///
/// ECMA-262 section 27.5: <https://tc39.es/ecma262/#sec-generator-objects>
extension JSRuntime {
  mutating func executeGenerator(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow) -> JSValue?
  {
    switch instruction {
    case .generatorStart(let register):
      let generator = try makeGenerator(state)
      set(register, state, .object(generator))
      suspend(generator, state, resume: nil)
      return try returnFromFrame(.object(generator), &state)
    case .yield(let resume, let source, let generator),
      .yieldDelegate(let resume, let source, let generator):
      guard let object = value(generator, state).object else { return nil }
      if hasSlots(.object(object), .asyncGenerator) {
        return try asyncGeneratorYield(object, value(source, state), resume: resume, &state)
      }
      suspend(object, state, resume: resume)
      if case .yieldDelegate = instruction {
        setGeneratorSlot(object, .yieldsResult, .true)
      }
      return try returnFromFrame(value(source, state), &state)
    default:
      try executeClass(instruction, &state)
      return nil
    }
  }

  /// OrdinaryCreateFromConstructor with %GeneratorPrototype% (or
  /// %AsyncGeneratorPrototype%) as the fallback: the generator's prototype
  /// is its function's `prototype`.
  private mutating func makeGenerator(_ state: ExecutionState) throws(JSThrow) -> JSObject {
    let isAsync = codes[state.codeID].isAsync
    let realm = realms[state.realm]
    var prototype = isAsync ? realm[.asyncGeneratorPrototype] : realm.generatorPrototype
    if let function = value(.callee, state).object,
      let found = try get(function, keys.prototype, receiver: .object(function)).object
    {
      prototype = found
    }
    var values = [JSValue](repeating: .undefined, count: GeneratorSlot.allCases.count)
    values[GeneratorSlot.code.rawValue] = .number(Double(state.codeID))
    values[GeneratorSlot.yieldsResult.rawValue] = .false
    return makeObject(
      prototype: prototype, slots: isAsync ? .asyncGenerator : .generator, values: values)
  }

  /// The value in `slot` of a generator's internal slots (or an async
  /// function's record's, or an async generator's), or nil if the object
  /// is none of them.
  func generatorSlot(_ generator: JSObject, _ slot: GeneratorSlot) -> JSValue? {
    guard let slots = heap.internalSlots(of: generator),
      slots.kind == InternalSlotKind.generator.rawValue
        || slots.kind == InternalSlotKind.asyncFunction.rawValue
        || slots.kind == InternalSlotKind.asyncGenerator.rawValue
    else { return nil }
    return slots.values[slot.rawValue]
  }

  mutating func setGeneratorSlot(
    _ generator: JSObject, _ slot: GeneratorSlot, _ value: JSValue
  ) {
    heap.withInternalSlots(of: generator) { $0.values[slot.rawValue] = value }
  }

  /// Saves the running frame's registers and position in the generator.
  mutating func suspend(_ generator: JSObject, _ state: ExecutionState, resume: Register?) {
    let count = codes[state.codeID].registerCount
    var cell = generatorSlot(generator, .registers)?.object
    if cell == nil {
      cell = heap.makeEnvironment(parent: nil, slotCount: count)
      setGeneratorSlot(generator, .registers, cell.map(JSValue.object) ?? .undefined)
    }
    guard let cell else { return }
    for position in 0..<count {
      heap.setEnvironmentSlot(position, of: cell, to: heap[register: state.base + position])
    }
    setGeneratorSlot(generator, .position, .number(Double(state.next)))
    let resumeIndex = resume.map { Double($0.index) } ?? -1
    setGeneratorSlot(generator, .resume, .number(resumeIndex))
    let suspended: GeneratorState = resume == nil ? .suspendedStart : .suspendedYield
    setGeneratorState(generator, suspended)
  }

  func generatorState(of generator: JSObject) -> GeneratorState? {
    generatorSlot(generator, .state)?.number.flatMap(GeneratorState.init)
  }

  /// GeneratorResume and GeneratorResumeAbrupt: runs the generator until it
  /// yields or finishes, and returns the iterator result.
  ///
  /// ECMA-262 section 27.5.3.3: <https://tc39.es/ecma262/#sec-generatorresume>
  mutating func resume(
    _ generatorValue: JSValue,
    with resumption: GeneratorResumption,
    _ sent: JSValue
  ) throws(JSThrow) -> JSValue {
    guard let generator = generatorValue.object, hasSlots(generatorValue, .generator),
      let state = generatorState(of: generator)
    else {
      throw makeError(.typeError, "Not a generator")
    }
    switch (state, resumption) {
    case (.executing, _): throw makeError(.typeError, "Generator is already running")
    case (.completed, .next): return .object(iteratorResult(.undefined, done: true))
    case (.completed, .return), (.suspendedStart, .return):
      setGeneratorState(generator, .completed)
      return .object(iteratorResult(sent, done: true))
    case (.completed, .throw), (.suspendedStart, .throw):
      setGeneratorState(generator, .completed)
      throw JSThrow(sent)
    default: break
    }
    if nestedRuns >= maximumNestedRuns {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    nestedRuns += 1
    defer { nestedRuns -= 1 }
    restoreFrame(
      of: generator, resumption: resumption, sent: sent, wasStarted: state == .suspendedYield)
    setGeneratorState(generator, .executing)
    let result: JSValue
    do {
      result = try run()
    } catch {
      setGeneratorState(generator, .completed)
      throw error
    }
    if generatorState(of: generator) == .suspendedYield {
      if generatorSlot(generator, .yieldsResult) == .true {
        setGeneratorSlot(generator, .yieldsResult, .false)
        return result
      }
      return .object(iteratorResult(result, done: false))
    }
    setGeneratorState(generator, .completed)
    return .object(iteratorResult(result, done: true))
  }

  mutating func setGeneratorState(_ generator: JSObject, _ state: GeneratorState) {
    setGeneratorSlot(generator, .state, .number(state.rawValue))
  }

  /// Puts the generator's frame back on the register file, with the value
  /// a resumption sends in the registers its `yield` named.
  mutating func restoreFrame(
    of generator: JSObject,
    resumption: GeneratorResumption,
    sent: JSValue,
    wasStarted: Bool
  ) {
    let codeID = Int(generatorSlot(generator, .code)?.number ?? 0)
    let position = Int(generatorSlot(generator, .position)?.number ?? 0)
    let count = codes[codeID].registerCount
    let base = heap.registerCount
    heap.pushRegisters(count)
    if let cell = generatorSlot(generator, .registers)?.object {
      for offset in 0..<count {
        heap[register: base + offset] = heap.environmentSlot(offset, of: cell)
      }
    }
    // An async arrow function's `this` may have been bound while it waited.
    if let cell = sharedThisCell(codeID: codeID, base: base) {
      heap[register: base + 1] = thisValue(in: cell)
    }
    let resume = generatorSlot(generator, .resume)?.number ?? -1
    if wasStarted, resume >= 0 {
      heap[register: base + Int(resume)] = sent
      heap[register: base + Int(resume) + 1] = .number(resumption.rawValue)
    }
    frames.append(
      Frame(
        codeID: codeID, next: position, base: base, returnRegister: nil, restoreHeight: base,
        argumentCount: 0, newTarget: .undefined, isConstruct: false))
  }
}
