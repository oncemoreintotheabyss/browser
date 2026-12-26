import JSBytecode
import JSHeap

/// The third dispatch: environments, globals, literals, functions, and
/// iteration.
extension JSRuntime {
  mutating func executeStructure(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .createEnvironment(let destination, let parent, let count):
      let environment = heap.makeEnvironment(
        parent: value(parent, state).object, slotCount: Int(count), initialValue: .empty)
      set(destination, state, .object(environment))
    case .copyEnvironment(let register):
      if let environment = value(register, state).object {
        set(register, state, .object(heap.copyEnvironment(environment)))
      }
    case .mapArgument(let arguments, let index, let environment, let slot):
      if let object = value(arguments, state).object, let scope = value(environment, state).object {
        heap.mapArgument(object, index: UInt32(index), toSlot: Int(slot), of: scope)
      }
    case .declareGlobals: try declareGlobals(state)
    case .getGlobalOrUndefined(let destination, let name):
      set(destination, state, try getGlobal(name, state, orUndefined: true))
    case .setGlobal(let name, let source): try setGlobal(name, value(source, state), state)
    case .initializeGlobalLexical(let name, let source):
      initializeGlobalLexical(key(name, state), value(source, state), state)
    case .defineGlobalFunction(let name, let source):
      try defineGlobalFunction(key(name, state), value(source, state), state)
    case .deleteGlobal(let destination, let name):
      set(destination, state, .boolean(try deleteGlobal(key(name, state), state)))
    case .deleteProperty(let destination, let object, let name):
      set(
        destination, state,
        .boolean(try deleteProperty(value(object, state), key(name, state), state)))
    case .deleteIndexed(let destination, let object, let keyRegister):
      let propertyKey = try toPropertyKey(value(keyRegister, state))
      set(
        destination, state, .boolean(try deleteProperty(value(object, state), propertyKey, state)))
    case .createClosure(let destination, let function, let environment):
      set(destination, state, makeClosure(function, environment: value(environment, state), state))
    case .setFunctionName(let function, let keyRegister):
      try setFunctionName(value(function, state), key: value(keyRegister, state))
    case .setHomeObject(let function, let home):
      setHomeObject(value(function, state), home: value(home, state))
    case .callWithSpread(let destination, let first): try callWithSpread(destination, first, &state)
    case .directEval(let destination, let first, let count, let site):
      try directEval(destination, first, Int(count), site, &state)
    case .directEvalWithSpread(let destination, let first, let site):
      try directEvalWithSpread(destination, first, site, &state)
    case .tailCall(let destination, let first, let count):
      try tailCall(destination, first, Int(count), &state)
    case .construct(let destination, let first, let count):
      try construct(destination, first, Int(count), &state)
    case .constructWithSpread(let destination, let first):
      try constructWithSpread(destination, first, &state)
    default: try executeLiteral(instruction, &state)
    }
  }

  private mutating func executeLiteral(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .newObject(let destination):
      set(destination, state, .object(heap.makeObject(prototype: realm(state).objectPrototype)))
    case .newArray(let destination): set(destination, state, .object(makeArray(state)))
    case .defineField(let object, let name, let source):
      try defineField(value(object, state), key(name, state), value(source, state))
    case .defineIndexedField(let object, let keyRegister, let source):
      let propertyKey = try toPropertyKey(value(keyRegister, state))
      try defineField(value(object, state), propertyKey, value(source, state))
    case .defineGetter(let object, let keyRegister, let function):
      try defineAccessor(
        value(object, state), value(keyRegister, state), getter: value(function, state))
    case .defineSetter(let object, let keyRegister, let function):
      try defineAccessor(
        value(object, state), value(keyRegister, state), setter: value(function, state))
    case .setPrototypeFromLiteral(let object, let prototype):
      setPrototypeFromLiteral(value(object, state), value(prototype, state))
    case .copyDataProperties(let target, let source, let excluded, let count):
      try copyDataProperties(
        value(target, state), from: value(source, state), excluding: excluded, count, state)
    case .appendElement(let array, let source):
      try appendElement(value(array, state), value(source, state))
    case .appendHole(let array): try appendHole(value(array, state))
    case .appendSpread(let array, let source):
      try appendSpread(value(array, state), value(source, state))
    case .newRegularExpression(let destination, let pattern, let flags):
      // A literal's pattern is checked at parse time; RegExpCreate cannot fail here.
      let regExp = try regExpCreate(
        state.code.constants[Int(pattern.index)], flags: state.code.constants[Int(flags.index)])
      set(destination, state, regExp)
    case .getTemplateObject(let destination, let site):
      set(destination, state, .object(try templateObject(site, state)))
    default: try executeIteration(instruction, &state)
    }
  }

  private mutating func executeIteration(_ instruction: Instruction, _ state: inout ExecutionState)
    throws(JSThrow)
  {
    switch instruction {
    case .getIterator(let record, let iterable):
      try getIterator(record, value(iterable, state), state)
    case .iteratorStep(let destination, let record, let label):
      if try !iteratorStep(destination, record, state) { try jump(to: label, &state) }
    case .delegateStep(let destination, let first, let label):
      if try delegateStep(destination, first, state) { try jump(to: label, &state) }
    case .asyncDelegateStep(let destination, let first, let label):
      if try asyncDelegateStep(destination, first, state) { try jump(to: label, &state) }
    case .iteratorClose(let record, let isThrow): try iteratorClose(record, isThrow: isThrow, state)
    case .iteratorRest(let destination, let record): try iteratorRest(destination, record, state)
    case .forInPrepare(let first, let object): try forInPrepare(first, value(object, state), state)
    case .forInNext(let destination, let first, let label):
      if try !forInNext(destination, first, state) { try jump(to: label, &state) }
    default: try executeAsyncIteration(instruction, &state)
    }
  }
}
