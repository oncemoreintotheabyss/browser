import JavaScriptCore
import ScriptEngineInterface

/// The system's JavaScriptCore behind ``PageScriptEngine``: the bootstrap script engine until
/// the project's own takes its place.
///
/// Every realm it makes shares one `JSVirtualMachine`'s context group, so they share a heap and
/// a collector, as the realms of one browsing context group do.
@MainActor
public final class JavaScriptCoreEngine: PageScriptEngine {
  private let virtualMachine: JSVirtualMachine
  private let contextGroup: JSContextGroupRef

  /// What every realm's bindings share, made in the engine's first context.
  private let agent: JSValue

  public init() {
    virtualMachine = JSVirtualMachine()
    let first: JSContext = JSContext(virtualMachine: virtualMachine)
    contextGroup = JSContextGetGroup(first.jsGlobalContextRef)
    agent = JSValue(newObjectIn: first)
  }

  public func makeWindowRealm(
    console: @escaping ConsoleSink,
    document: DocumentHost?
  ) -> any ScriptRealm {
    JavaScriptCoreRealm(
      contextGroup: contextGroup, agent: agent, console: console, document: document)
  }
}
