import JSBytecode
import JSHeap

/// [[GeneratorState]].
enum GeneratorState: Double {
  case suspendedStart = 0
  case suspendedYield = 1
  case executing = 2
  case completed = 3
}

/// How a generator is resumed: GeneratorResume and GeneratorResumeAbrupt.
enum GeneratorResumption: Double {
  case next = 0
  case `throw` = 1
  case `return` = 2
}

/// Generators: a generator's frame is saved in it while suspended (its
/// registers in an environment cell, its code and position as numbers), and
/// each resumption runs the frame again in a run loop of its own.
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
      suspend(object, state, resume: resume)
      if case .yieldDelegate = instruction {
        defineBuiltinProperty(object, keys.generatorYieldsResult, .true)
      }
      return try returnFromFrame(value(source, state), &state)
    default:
      try executeClass(instruction, &state)
      return nil
    }
  }

  /// OrdinaryCreateFromConstructor with %GeneratorPrototype% as the
  /// fallback: the generator's prototype is its function's `prototype`.
  private mutating func makeGenerator(_ state: ExecutionState) throws(JSThrow) -> JSObject {
    var prototype = realms[state.realm].generatorPrototype
    if let function = value(.callee, state).object,
      let found = try get(function, keys.prototype, receiver: .object(function)).object
    {
      prototype = found
    }
    return heap.makeObject(prototype: prototype)
  }

  /// Saves the running frame's registers and position in the generator.
  private mutating func suspend(_ generator: JSObject, _ state: ExecutionState, resume: Register?) {
    let count = codes[state.codeID].registerCount
    var cell = heap.getOwnProperty(generator, keys.generatorRegisters)?.value?.object
    if cell == nil {
      cell = heap.makeEnvironment(parent: nil, slotCount: count)
      defineBuiltinProperty(
        generator, keys.generatorRegisters, cell.map(JSValue.object) ?? .undefined)
      defineBuiltinProperty(generator, keys.generatorCode, .number(Double(state.codeID)))
    }
    guard let cell else { return }
    for position in 0..<count {
      heap.setEnvironmentSlot(position, of: cell, to: heap[register: state.base + position])
    }
    defineBuiltinProperty(generator, keys.generatorPosition, .number(Double(state.next)))
    let resumeIndex = resume.map { Double($0.index) } ?? -1
    defineBuiltinProperty(generator, keys.generatorResume, .number(resumeIndex))
    let suspended: GeneratorState = resume == nil ? .suspendedStart : .suspendedYield
    defineBuiltinProperty(generator, keys.generatorState, .number(suspended.rawValue))
  }

  func generatorState(of generator: JSObject) -> GeneratorState? {
    heap.getOwnProperty(generator, keys.generatorState)?.value?.number.flatMap(GeneratorState.init)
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
    guard let generator = generatorValue.object, let state = generatorState(of: generator) else {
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
      if heap.getOwnProperty(generator, keys.generatorYieldsResult)?.value == .true {
        defineBuiltinProperty(generator, keys.generatorYieldsResult, .false)
        return result
      }
      return .object(iteratorResult(result, done: false))
    }
    setGeneratorState(generator, .completed)
    return .object(iteratorResult(result, done: true))
  }

  private mutating func setGeneratorState(_ generator: JSObject, _ state: GeneratorState) {
    defineBuiltinProperty(generator, keys.generatorState, .number(state.rawValue))
  }

  /// Puts the generator's frame back on the register file, with the value
  /// a resumption sends in the registers its `yield` named.
  private mutating func restoreFrame(
    of generator: JSObject,
    resumption: GeneratorResumption,
    sent: JSValue,
    wasStarted: Bool
  ) {
    let codeID = Int(heap.getOwnProperty(generator, keys.generatorCode)?.value?.number ?? 0)
    let position = Int(heap.getOwnProperty(generator, keys.generatorPosition)?.value?.number ?? 0)
    let count = codes[codeID].registerCount
    let base = heap.registerCount
    heap.pushRegisters(count)
    if let cell = heap.getOwnProperty(generator, keys.generatorRegisters)?.value?.object {
      for offset in 0..<count {
        heap[register: base + offset] = heap.environmentSlot(offset, of: cell)
      }
    }
    let resume = heap.getOwnProperty(generator, keys.generatorResume)?.value?.number ?? -1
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
