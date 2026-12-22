import JSBytecode
import JSHeap

/// A Source Text Module Record: one module the runtime has loaded, by its
/// number in `JSRuntime.modules`. Its environment, namespace, error, and
/// promises are persistent roots, so they live as long as the runtime.
///
/// ECMA-262 section 16.2.1.7: <https://tc39.es/ecma262/#sec-source-text-module-records>
struct ModuleRecord {
  /// The host's name for the module, which the loader resolves specifiers
  /// against.
  let key: String
  /// The module's code, loaded.
  let codeID: Int
  let declarations: ModuleDeclarations
  let realm: Int
  /// The module environment, whose slots the code's tables number.
  let environment: JSObject
  /// The module each of `declarations.requestedModules` names, once loaded.
  var requested: [Int] = []
  var status = ModuleStatus.new
  var dfsIndex = 0
  var dfsAncestorIndex = 0
  var namespace: JSObject?
  /// The deferred namespace (`import defer * as ns`), a namespace object of
  /// its own that evaluates the module when first used.
  var deferredNamespace: JSObject?
  /// [[EvaluationError]]: what its evaluation threw, if it threw.
  var evaluationError: JSValue?
  /// [[CycleRoot]].
  var cycleRoot: Int?
  var asyncEvaluationOrder = AsyncEvaluationOrder.unset
  /// [[TopLevelCapability]]'s promise, for a module Evaluate was asked of.
  var topLevelPromise: JSObject?
  var asyncParentModules: [Int] = []
  var pendingAsyncDependencies = 0
  /// The `import.meta` object, made the first time it is asked for.
  var importMeta: JSObject?

  init(
    key: String, codeID: Int, declarations: ModuleDeclarations, realm: Int, environment: JSObject
  ) {
    self.key = key
    self.codeID = codeID
    self.declarations = declarations
    self.realm = realm
    self.environment = environment
  }
}

/// [[Status]] of a Cyclic Module Record.
enum ModuleStatus {
  case new
  case unlinked
  case linking
  case linked
  case evaluating
  case evaluatingAsync
  case evaluated
}

/// [[AsyncEvaluationOrder]]: unset for a module that never waited, the
/// order in which modules became async while one waits, then done.
enum AsyncEvaluationOrder: Equatable {
  case unset
  case order(Int)
  case done

  /// Whether [[AsyncEvaluation]] is true: the module is or was async.
  var isAsync: Bool { self != .unset }
}

/// HostLoadImportedModule for an embedder whose modules are at hand: which
/// module a specifier names, and that module's source text.
public struct ModuleLoader {
  /// The key of the module `specifier` names when the module with key
  /// `referrer` imports it (a resolved path or URL), or nil if it names
  /// none. The same key is the same module.
  public var resolve: (_ specifier: String, _ referrer: String) -> String?
  /// The source text of the module with the key, or nil if there is none.
  public var load: (_ key: String) -> String?

  public init(
    resolve: @escaping (_ specifier: String, _ referrer: String) -> String?,
    load: @escaping (_ key: String) -> String?
  ) {
    self.resolve = resolve
    self.load = load
  }
}
