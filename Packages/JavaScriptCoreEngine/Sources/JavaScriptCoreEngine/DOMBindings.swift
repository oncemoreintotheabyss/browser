import DOM
import Foundation
import JavaScriptCore
import ScriptEngineInterface

/// The DOM bindings of one realm: the scripts in `Bindings/` define the interfaces
/// (`Node`, `Element`, `Document`, ...) in JavaScript, over native functions that read and
/// change the page's tree through its ``DocumentHost``.
///
/// Nodes cross to the scripts as handles, small integers this object hands out once per
/// node; the scripts keep one wrapper per handle, so a node is the same object every time
/// a script meets it.
@MainActor
final class DOMBindings {
  let host: DocumentHost
  let context: JSContext

  /// The functions the binding scripts call, which page scripts never see.
  let native: JSValue

  /// What the binding scripts share with each other and with Swift.
  let shared: JSValue

  /// The realm's streamed fetches in flight and their bodies.
  let streamedFetches = StreamedFetches()

  /// The realm's WebSocket connections until each closes.
  let webSocketConnections = WebSocketConnections()

  /// The windows of the document's iframes.
  let childWindows: ChildWindows

  /// The window's place among the page's windows; nil once the window is detached.
  var navigable: Navigable?

  /// For an iframe's window, navigates its iframe, as its parent's bindings do for a new
  /// `src`; nil for a top-level window, which cannot navigate.
  var navigatesFrame: (@MainActor (NavigationRequest) -> Void)?

  /// For an auxiliary window, closes it, as its opener's bindings do; nil for any other
  /// window, which a script cannot close.
  var closesWindow: (@MainActor () -> Void)?

  /// The initial about:blank window this one replaced, until this one has its document.
  var replacedInitialWindow: DOMBindings?

  /// The windows this window's `window.open()` opened.
  lazy var auxiliaryWindows = AuxiliaryWindows(
    contextGroup: childWindows.contextGroup, agent: childWindows.agent,
    console: childWindows.console)

  /// Runs a script in this realm, reporting an uncaught exception at the window: how the
  /// page runs a `script` element's script (`ScriptElementPreparation.run(_:)`).
  var runsScript: (@MainActor (ScriptSource) -> Void)?

  /// The `script` elements that have already started: every one the parser, `innerHTML`, or
  /// `DOMParser` made, and every one a script inserted, once it was handed to the page.
  var startedScripts: Set<NodeID> = []

  /// Whether a script has met a `script` element. Until one has, a mutation does not look
  /// for scripts to prepare.
  var mayHaveInsertedScripts = false

  /// The script text of each `script` element a script has met, kept when the page checks
  /// Trusted Types.
  var scriptTexts: [NodeID: String] = [:]

  /// The `script` element whose script is running, which `document.currentScript` names.
  var currentScript: NodeID?

  /// The `link` elements connected to the document when the bindings last looked.
  var connectedLinks: Set<NodeID> = []

  /// Whether a script has met a `link` element. Until one has, a mutation does not look for
  /// links it connected.
  var mayHaveInsertedLinks = false

  /// The HTML, SVG, and MathML elements connected to the document when the bindings last
  /// looked for nonces to hide.
  var connectedNonceables: Set<NodeID> = []

  /// What the page's Content Security Policy checks have said of the inline styles.
  var inlineStyleChecks = InlineStyleChecks()

  private var nodes: [NodeID] = []
  private var handles: [NodeID: Int] = [:]

  /// The handles of the `Attr` nodes the scripts have met.
  let attributeHandles = AttributeHandles()

  init(host: DocumentHost, context: JSContext, childWindows: ChildWindows) {
    self.host = host
    self.context = context
    self.childWindows = childWindows
    native = JSValue(newObjectIn: context)
    shared = JSValue(newObjectIn: context)
  }

  /// Defines the native functions, runs the binding scripts, and becomes the host's
  /// `violationReporting`, `scriptElementEvents`, `loadEvents`, and `cryptographicNonces`.
  func install() {
    defer {
      host.violationReporting = self
      host.scriptElementEvents = self
      host.loadEvents = self
      host.cryptographicNonces = self
    }
    installNodeFunctions()
    installScriptFunctions()
    installDocumentReadiness()
    installScriptTextFunctions()
    installFrameFunctions()
    installAuxiliaryWindowFunctions()
    installTargetNavigationFunctions()
    installImageFunctions()
    installCanvasFunctions()
    installMediaFunctions()
    installLinkedResourceFunctions()
    installMarkupFunctions()
    installResponseDocumentFunctions()
    installTextEditingFunctions()
    installStyleFunctions()
    installStyleDeclarationFunctions()
    installTimerFunctions()
    installHeaderFunctions()
    installURLFunctions()
    installURLPatternFunctions()
    installFetchFunctions()
    installFormFunctions()
    installMIMETypeFunctions()
    installTextEncodingFunctions()
    installBase64Functions()
    installRandomByteFunctions()
    installCookieStoreFunctions()
    installDocumentCookieFunctions()
    installDocumentPropertyFunctions()
    installEventHandlerAttributeFunctions()
    installDocumentNodeFunctions()
    installDOMImplementationFunctions()
    installSanitizerFunctions()
    installTrustedTypesFunctions()
    installWebSocketFunctions()
    installWindowGeometryFunctions()
    for script in BindingScript.all {
      script.run(in: context, withArguments: [native, shared])
    }
  }

  /// Defines the native functions behind the DOM Standard's nodes.
  private func installNodeFunctions() {
    installTreeFunctions()
    installNodeComparisonFunctions()
    installRangeFunctions()
    installElementFunctions()
    installNamespacedAttributeFunctions()
    installAttributeNodeFunctions()
    installQueryFunctions()
    installMutationFunctions()
  }

  func handle(for node: NodeID) -> Int {
    if let handle = handles[node] { return handle }
    nodes.append(node)
    handles[node] = nodes.count - 1
    return nodes.count - 1
  }

  /// The handle the scripts already know `node` by, or nil when they have never met it.
  func existingHandle(for node: NodeID) -> Int? { handles[node] }

  func node(for value: JSValue) -> NodeID? {
    guard value.isNumber else { return nil }
    let handle = Int(value.toInt32())
    return nodes.indices.contains(handle) ? nodes[handle] : nil
  }

  /// Adds a native function: `body` gets the arguments, and a `DOMError` it throws reaches
  /// the script as a `DOMException`.
  ///
  /// The realm's JavaScript heap keeps `body`, and the bindings keep the heap's context, so
  /// a `body` that uses the bindings captures them `[unowned self]`: a strong capture is a
  /// cycle no garbage collector sees, and the realm would never be freed (#2304).
  func define(
    _ name: String,
    _ body: @escaping @MainActor (NativeArguments) throws(DOMError) -> NativeResult
  ) {
    // JavaScriptCore calls back on the thread that runs the script, which is the main
    // actor's: realms are main actor objects.
    // Weak: a script may still hold a function of a realm that was freed, which then
    // returns `undefined`.
    let function: @convention(block) () -> JSValue? = { [weak self] in
      var returned: JSValue?
      MainActor.assumeIsolated {
        returned = self?.call(body)
      }
      return returned
    }
    native.setObject(function, forKeyedSubscript: name as NSString)
  }

  private func call(
    _ body: @MainActor (NativeArguments) throws(DOMError) -> NativeResult
  ) -> JSValue? {
    let values = JSContext.currentArguments() as? [JSValue] ?? []
    do throws(DOMError) {
      let result = try body(NativeArguments(values: values, bindings: self))
      return value(of: result)
    } catch {
      throwDOMException(error)
      return nil
    }
  }

  private func throwDOMException(_ error: DOMError) {
    let exception = shared.invokeMethod(
      "makeDOMException", withArguments: [error.exceptionName, error.exceptionName])
    context.exception = exception
  }
}
