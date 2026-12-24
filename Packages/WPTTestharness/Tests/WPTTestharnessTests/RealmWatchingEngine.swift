import JavaScriptCoreEngine
import ScriptEngineInterface

/// JavaScriptCore, keeping a weak reference to each realm it makes, so a test can see that a
/// page run frees its realms once it is over.
@MainActor
final class RealmWatchingEngine: PageScriptEngine {
  private let engine = JavaScriptCoreEngine()
  private var realms: [WeakRealm] = []

  private struct WeakRealm {
    weak var realm: (any ScriptRealm)?
  }

  /// How many of the realms it made are still alive.
  var liveRealms: Int { realms.count { $0.realm != nil } }

  func makeWindowRealm(console: @escaping ConsoleSink, document: DocumentHost?) -> any ScriptRealm {
    let realm = engine.makeWindowRealm(console: console, document: document)
    realms.append(WeakRealm(realm: realm))
    return realm
  }
}
