import JSBytecode
import JSHeap

/// One call in progress. The registers are a window of the heap's register
/// file starting at `base`: the callee, `this`, the arguments, then the
/// locals and temporaries of the code.
struct Frame {
  var codeID: Int
  /// The next instruction, saved while the frame is not the running one.
  var next: Int
  var base: Int
  /// Where the caller wants the result, or nil when the frame returns to
  /// Swift: the frame a run loop started with.
  var returnRegister: Int?
  /// The height of the register file to restore when the frame ends.
  var restoreHeight: Int
  var argumentCount: Int
  /// `new.target`. It is the callee or reachable from it, so it needs no
  /// root of its own.
  var newTarget: JSValue
  /// Whether the frame is a [[Construct]]: a result that is not an object
  /// is replaced by `this`.
  var isConstruct: Bool
}

/// The running frame's state, kept in the run loop's locals, with the parts
/// of its code that instructions read, so reading them copies nothing.
/// Each call and return makes one, so it holds as few references as it can:
/// the code, and its instructions, which every step reads.
struct ExecutionState {
  /// The position of the next instruction.
  var next: Int
  var base: Int
  var codeID: Int
  var code: LoadedCode
  var instructions: [Instruction]
  var cacheBase: Int
  var isStrict: Bool
  var realm: Int
}

/// A call to a host function: what it was called with. The arguments are in
/// registers, so they stay alive for the whole call.
public struct HostCall {
  public let callee: JSValue
  public let this: JSValue
  let argumentsBase: Int
  public let argumentCount: Int
  /// Undefined for [[Call]], the constructor for [[Construct]].
  public let newTarget: JSValue
  /// The callee's `HostFunctionSlots.data`.
  public let data: JSValue
}

extension JSRuntime {
  /// The argument at `index`, or undefined past the end.
  public func argument(_ call: HostCall, _ index: Int) -> JSValue {
    index < call.argumentCount ? heap[register: call.argumentsBase + index] : .undefined
  }

  /// Every argument of the call.
  public func arguments(_ call: HostCall) -> [JSValue] {
    (0..<call.argumentCount).map { heap[register: call.argumentsBase + $0] }
  }

  func loadState() -> ExecutionState {
    let frame = frames[frames.count - 1]
    let code = codes[frame.codeID]
    return ExecutionState(
      next: frame.next, base: frame.base, codeID: frame.codeID, code: code,
      instructions: code.instructions, cacheBase: code.cacheBase,
      isStrict: code.isStrict, realm: Int(code.realm))
  }

  @inline(__always)
  func value(_ register: Register, _ state: ExecutionState) -> JSValue {
    heap[register: state.base + Int(register.index)]
  }

  @inline(__always)
  mutating func set(_ register: Register, _ state: ExecutionState, _ value: JSValue) {
    heap[register: state.base + Int(register.index)] = value
  }
}
