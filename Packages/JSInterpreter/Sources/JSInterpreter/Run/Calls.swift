import JSBytecode
import JSHeap

/// Calls between frames of the run loop. An ECMAScript function called from
/// the run loop gets a frame in the same loop, with no native recursion; a
/// host function is called directly; a bound function goes through
/// `callFunction`.
extension JSRuntime {
  /// `call`: the callee, `this`, and the arguments are in registers from
  /// `first`.
  mutating func call(
    _ destination: Register,
    _ first: Register,
    _ count: Int,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let base = state.base + Int(first.index)
    let callee = heap[register: base]
    guard let slots = heap.callableSlots(of: callee) else {
      throw makeError(.typeError, "\(describeForError(callee)) is not a function")
    }
    let returnRegister = state.base + Int(destination.index)
    switch slots {
    case .function(let function):
      if function.flags.contains(.classConstructor) { throw classConstructorCalled(function) }
      try safepoint()
      frames[frames.count - 1].next = state.next
      try pushFrame(
        function, base: base, argumentCount: count, returnRegister: returnRegister,
        newTarget: .undefined)
      state = loadState()
    case .host(let host):
      let call = HostCall(
        callee: callee, this: heap[register: base + 1], argumentsBase: base + 2,
        argumentCount: count, newTarget: .undefined, data: host.data)
      // Saved for the stack trace of an error the host function makes.
      frames[frames.count - 1].next = state.next
      heap[register: returnRegister] = try callHost(host, call)
    case .bound:
      let arguments = (0..<count).map { heap[register: base + 2 + $0] }
      heap[register: returnRegister] = try callFunction(
        callee, this: heap[register: base + 1], arguments: arguments)
    }
  }

  /// `tailCall`: PrepareForTailCall, then the call. An ECMAScript function
  /// takes the running frame's place, with the callee, `this`, and the
  /// arguments moved to its base, and returns where the frame would have.
  /// A bound function or a Proxy is followed to the function it calls
  /// (`tailCallee(_:)`), which takes the frame's place in turn.
  /// A [[Construct]] frame must still replace a result that is not an
  /// object, and other callees run no frame, so those make an ordinary call
  /// and the `return` after it finishes.
  ///
  /// ECMA-262 section 15.10.3:
  /// <https://tc39.es/ecma262/#sec-preparefortailcall>
  mutating func tailCall(
    _ destination: Register,
    _ first: Register,
    _ count: Int,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let base = state.base + Int(first.index)
    guard !frames[frames.count - 1].isConstruct, isTailCallable(heap[register: base]) else {
      try call(destination, first, count, &state)
      return
    }
    try safepoint()
    let pending = PendingCall(
      callee: heap[register: base], this: heap[register: base + 1],
      arguments: (0..<count).map { heap[register: base + 2 + $0] })
    let resolved = try tailCallee(pending)
    guard case .function(let function) = heap.callableSlots(of: resolved.callee),
      !function.flags.contains(.classConstructor)
    else {
      heap[register: state.base + Int(destination.index)] = try callFunction(
        resolved.callee, this: resolved.this, arguments: resolved.arguments)
      return
    }
    try replaceFrame(with: function, resolved, &state)
  }

  /// The TypeError of calling a class constructor without `new`, made in
  /// the constructor's realm, as its [[Call]] makes it in the callee's
  /// context (10.2.1 step 2).
  mutating func classConstructorCalled(_ function: FunctionSlots) -> JSThrow {
    let realm = realms[Int(function.realm)]
    let message = "A class constructor cannot be called without new"
    return JSThrow(.object(makeErrorObject(.typeError, message, realm: realm)))
  }

  /// Whether a tail call to `callee` can replace the frame: an ECMAScript
  /// function that is not a class constructor, or a bound function or a
  /// Proxy, which may lead to one.
  private mutating func isTailCallable(_ callee: JSValue) -> Bool {
    switch heap.callableSlots(of: callee) {
    case .function(let function): !function.flags.contains(.classConstructor)
    case .bound: true
    case .host(let host): host.function == closureNumber(.proxyCall)
    case nil: false
    }
  }

  /// Pops the running frame and starts `function` in its place, with the
  /// call's callee, `this`, and arguments at the frame's base, returning
  /// where the frame would have.
  private mutating func replaceFrame(
    with function: FunctionSlots,
    _ pending: PendingCall,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let frame = frames[frames.count - 1]
    let window = [pending.callee, pending.this] + pending.arguments
    frames.removeLast()
    heap.truncateRegisters(to: frame.restoreHeight)
    let needed = frame.base + window.count
    if heap.registerCount < needed { heap.pushRegisters(needed - heap.registerCount) }
    for (offset, value) in window.enumerated() { heap[register: frame.base + offset] = value }
    try pushFrame(
      function, base: frame.base, argumentCount: pending.arguments.count,
      returnRegister: frame.returnRegister, newTarget: .undefined)
    frames[frames.count - 1].restoreHeight = frame.restoreHeight
    state = loadState()
  }

  /// Starts a frame for an ECMAScript function whose callee, `this`, and
  /// arguments are already in registers from `base`: PrepareForOrdinaryCall,
  /// OrdinaryCallBindThis, and the parts of FunctionDeclarationInstantiation
  /// the compiler leaves to the interpreter (the arguments object and the
  /// rest parameter). A frame with a `new.target` is a [[Construct]].
  ///
  /// ECMA-262 section 10.2.1:
  /// <https://tc39.es/ecma262/#sec-ecmascript-function-objects-call-thisargument-argumentslist>
  mutating func pushFrame(
    _ function: FunctionSlots,
    base: Int,
    argumentCount: Int,
    returnRegister: Int?,
    newTarget: JSValue
  ) throws(JSThrow) {
    let isConstruct = !newTarget.isUndefined
    if frames.count >= maximumCallDepth {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    let code = codes[Int(function.code)]
    let restoreHeight = heap.registerCount
    let needed = base + max(code.registerCount, 2 + argumentCount)
    if heap.registerCount < needed { heap.pushRegisters(needed - heap.registerCount) }
    let hasExtras = code.block.restRegister != nil || code.block.argumentsRegister != nil
    let extras =
      hasExtras
      ? try extraArguments(code, base: base, argumentCount: argumentCount)
      : (rest: JSValue.undefined, arguments: JSValue.undefined)
    // Registers pushed for this frame are undefined already.
    let firstCleared = base + 2 + min(argumentCount, code.parameterCount)
    let endCleared = min(base + code.registerCount, restoreHeight)
    for position in firstCleared..<max(firstCleared, endCleared) {
      heap[register: position] = .undefined
    }
    if let rest = code.block.restRegister { heap[register: base + Int(rest.index)] = extras.rest }
    if let arguments = code.block.argumentsRegister {
      heap[register: base + Int(arguments.index)] = extras.arguments
    }
    var frameNewTarget = newTarget
    if function.flags.contains(.lexicalThis) {
      let cell = code.sharesThis ? function.lexicalThis.object : nil
      heap[register: base + 1] = cell.map { thisValue(in: $0) } ?? function.lexicalThis
      frameNewTarget = function.lexicalNewTarget
    } else if !function.flags.contains(.strict), code.usesThis {
      heap[register: base + 1] = try sloppyThis(heap[register: base + 1], realm: code.realm)
    }
    frames.append(
      Frame(
        codeID: Int(function.code), next: 0, base: base, returnRegister: returnRegister,
        restoreHeight: restoreHeight, argumentCount: argumentCount, newTarget: frameNewTarget,
        isConstruct: isConstruct))
  }

  /// The rest array and the arguments object, made before the registers
  /// they read are cleared.
  private mutating func extraArguments(_ code: LoadedCode, base: Int, argumentCount: Int)
    throws(JSThrow) -> (rest: JSValue, arguments: JSValue)
  {
    var rest = JSValue.undefined
    var arguments = JSValue.undefined
    let realm = realms[Int(code.realm)]
    if code.block.restRegister != nil {
      let values = (code.parameterCount..<max(argumentCount, code.parameterCount)).map {
        heap[register: base + 2 + $0]
      }
      rest = .object(try makeArray(values, prototype: realm.arrayPrototype))
    }
    if code.block.argumentsRegister != nil {
      let values = (0..<argumentCount).map { heap[register: base + 2 + $0] }
      arguments = .object(
        try makeArgumentsObject(
          values, callee: heap[register: base],
          isMapped: code.block.flags.contains(.mappedArguments), realm: realm))
    }
    return (rest, arguments)
  }

  /// OrdinaryCallBindThis for sloppy mode code: undefined and null become
  /// the global `this`, primitives their wrapper objects.
  private mutating func sloppyThis(_ thisArgument: JSValue, realm: UInt32) throws(JSThrow)
    -> JSValue
  {
    if thisArgument.isNullish { return .object(realms[Int(realm)].globalThisValue) }
    if thisArgument.isObject { return thisArgument }
    return .object(try toObject(thisArgument))
  }

  /// `return`: ends the frame. Returns the result if the frame was the one
  /// its run loop started with; otherwise resumes the caller.
  mutating func returnFromFrame(_ result: JSValue, _ state: inout ExecutionState) throws(JSThrow)
    -> JSValue?
  {
    var value = result
    if let frame = frames.last, frame.isConstruct, !value.isObject {
      let this = heap[register: frame.base + 1]
      do {
        value =
          codes[frame.codeID].isDerived ? try derivedConstructorResult(value, this: this) : this
      } catch {
        // [[Construct]] checks the result after the body is left, so no
        // handler of the constructor's own may catch it: unwinding starts
        // past its last instruction, outside every handler's range.
        state.next = state.instructions.count + 1
        throw error
      }
    }
    let frame = frames.removeLast()
    heap.truncateRegisters(to: frame.restoreHeight)
    guard let returnRegister = frame.returnRegister else { return value }
    heap[register: returnRegister] = value
    state = loadState()
    try safepoint()
    return nil
  }

  mutating func callHost(_ host: HostFunctionSlots, _ call: HostCall) throws(JSThrow) -> JSValue {
    if frames.count >= maximumCallDepth {
      throw makeError(.rangeError, "Maximum call stack size exceeded")
    }
    let function = hostFunctions[Int(host.function)]
    builtinCalls.append(
      BuiltinCall(frameCount: frames.count, realm: host.realm, callee: call.callee))
    defer { builtinCalls.removeLast() }
    return try function(&self, call)
  }

  /// The [[Environment]] of a function, or undefined.
  func closureEnvironment(of callee: JSValue) -> JSValue {
    guard case .function(let slots) = heap.callableSlots(of: callee) else { return .undefined }
    return slots.environment
  }
}
