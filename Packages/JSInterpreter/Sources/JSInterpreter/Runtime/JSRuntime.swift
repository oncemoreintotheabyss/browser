import Foundation
import JSBytecode
import JSHeap
import JSParser

/// A built-in function implemented in Swift. It reads its arguments from
/// the call and returns its result, or throws.
public typealias HostFunction = (inout JSRuntime, HostCall) throws(JSThrow) -> JSValue

/// One agent's JavaScript engine: its heap, its realms, the code loaded into
/// it, and the run loop. Noncopyable, like the heap it owns; pass it
/// `inout`.
public struct JSRuntime: ~Copyable {
  public var heap: JSHeap
  var realms: [Realm] = []
  var codes: [LoadedCode] = []
  /// One inline cache per instruction of every loaded code, from each
  /// code's `cacheBase`.
  var caches: [CachedProperty?] = []
  var hostFunctions: [HostFunction] = []
  /// The frames of the running calls, innermost last.
  var frames: [Frame] = []
  /// The running calls of built-in functions, innermost last, so that a
  /// built-in runs in its own realm rather than its caller's.
  var builtinCalls: [BuiltinCall] = []
  var keys: CommonKeys
  var symbols: WellKnownSymbols
  /// Where `print` writes.
  public var output: (String) -> Void = { Swift.print($0) }
  /// The time zone Date's local time is in.
  public var timeZone = TimeZone.current
  /// When set, a script that runs this many loop iterations and calls
  /// without finishing is stopped with an error: for test runners.
  public var stepLimit: Int?
  var stepsTaken = 0
  /// Set when the step limit stops a script: no handler may catch that.
  var isInterrupted = false
  /// Calls deeper than this throw a RangeError instead of exhausting the
  /// native stack.
  public var maximumCallDepth = 10_000
  /// Calls from Swift into scripts (getters, `valueOf`, callbacks of
  /// built-ins) nest run loops on the native stack; deeper than this throws
  /// a RangeError. Calls between scripts do not count.
  public var maximumNestedRuns = 300
  var nestedRuns = 0
  /// The GlobalSymbolRegistry of `Symbol.for`, keyed by code units, shared
  /// by every realm. Its symbols are persistent roots: they never die.
  var symbolRegistry: [[UInt16]: JSSymbol] = [:]
  /// [[KeptAlive]]: what WeakRefs made or dereferenced during the running
  /// job, until ClearKeptObjects.
  var keptObjects: [PersistentRoot] = []
  /// Every FinalizationRegistry, weakly, for `runFinalizationCleanup`.
  var finalizationRegistries: [WeakReference] = []
  /// Compiled regular expressions, one per distinct source and flags; a
  /// RegExp object's internal slots hold its matcher's position here.
  var regExpMatchers = RegExpMatcherTable()
  /// The host function number of each `BuiltinClosure`, registered the
  /// first time one is made.
  var closureNumbers: [BuiltinClosure: UInt32] = [:]
  /// The promise jobs queued and not yet run or taken by the host, oldest
  /// first: HostEnqueuePromiseJob's queue.
  var pendingJobs: [PromiseJob] = []
  /// HostPromiseRejectionTracker, if the host wants to hear of rejections
  /// no handler saw.
  public var promiseRejectionTracker: PromiseRejectionTracker?

  public init(policy: CollectionPolicy = .standard) {
    var heap = JSHeap(policy: policy)
    keys = CommonKeys(&heap)
    symbols = WellKnownSymbols(&heap)
    self.heap = heap
    realms.append(makeRealm())
  }

  /// The realm scripts run in unless told otherwise.
  public var mainRealm: Int { 0 }

  /// Parses, compiles, and runs a Script in a realm, returning its
  /// completion value. Top-level `let`, `const`, and functions persist from
  /// one script to the next, as they do between `<script>` elements.
  public mutating func evaluateScript(_ source: String, realm: Int = 0) throws(JSEvaluationError)
    -> JSValue
  {
    let code = try Self.compile(source)
    do {
      return try run(code, realm: realm)
    } catch {
      throw .uncaught(error.value)
    }
  }

  /// Parses and compiles a Script, telling a syntax error from a construct
  /// the compiler does not support yet.
  public static func compile(_ source: String) throws(JSEvaluationError) -> CodeBlock {
    let tree: JSSyntaxTree
    do {
      tree = try JSParser(source: source, sourceType: .script).parse()
    } catch {
      throw .syntax(error.message)
    }
    do {
      return try JSCompiler.compileScript(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source)
    } catch {
      throw .unsupported(error.message)
    }
  }

  /// Parses and compiles a Module (see `JSCompiler.compileModule`).
  public static func compileModule(_ source: String) throws(JSEvaluationError) -> CodeBlock {
    let tree: JSSyntaxTree
    do {
      tree = try JSParser(source: source, sourceType: .module).parse()
    } catch {
      throw .syntax(error.message)
    }
    do {
      return try JSCompiler.compileModule(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source)
    } catch {
      throw .unsupported(error.message)
    }
  }

  /// Runs a compiled Module in a realm, with `this` undefined, and returns
  /// the promise of its evaluation: it settles once the module's body,
  /// top-level `await`s included, has finished, when the embedder runs
  /// the pending jobs.
  public mutating func runModule(_ code: CodeBlock, realm: Int = 0) throws(JSThrow) -> JSValue {
    stepsTaken = 0
    isInterrupted = false
    defer { clearKeptObjects() }
    guard let declarations = code.module else {
      throw makeError(.typeError, "Not a module")
    }
    if !declarations.requestedModules.isEmpty {
      throw JSThrow(.string(heap.makeString("Importing modules is not supported yet")))
    }
    let codeID = load(code, realm: UInt32(realm))
    let environment = makeModuleEnvironment(codeID, declarations)
    let slots = FunctionSlots(
      code: UInt32(codeID), realm: UInt32(realm), environment: .object(environment),
      flags: [.strict])
    let module = heap.makeFunction(slots, prototype: realms[realm].functionPrototype)
    return try callCode(
      slots, callee: .object(module), this: .undefined, arguments: [], newTarget: .undefined)
  }

  /// Runs a compiled Script in a realm.
  public mutating func run(_ code: CodeBlock, realm: Int = 0) throws(JSThrow) -> JSValue {
    stepsTaken = 0
    isInterrupted = false
    defer { clearKeptObjects() }
    return try runNested(code, realm: realm)
  }

  /// Runs a compiled Script from code that is already running (the
  /// Function constructor, indirect eval), keeping the step count.
  mutating func runNested(_ code: CodeBlock, realm: Int) throws(JSThrow) -> JSValue {
    let codeID = load(code, realm: UInt32(realm))
    let global = JSValue.object(realms[realm].globalObject)
    // A Script's `this` is the global object, already bound: it is strict
    // as far as OrdinaryCallBindThis is concerned.
    let script = FunctionSlots(code: UInt32(codeID), realm: UInt32(realm), flags: [.strict])
    return try callCode(
      script, callee: .undefined, this: global, arguments: [], newTarget: .undefined)
  }
}
