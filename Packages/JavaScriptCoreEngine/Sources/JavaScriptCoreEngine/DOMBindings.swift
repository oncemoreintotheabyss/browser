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

  /// For an iframe's window, navigates its iframe to a URL, as its parent's bindings do for a
  /// new `src`; nil for a top-level window, which cannot navigate.
  var navigatesFrame: (@MainActor (String) -> Void)?

  /// For an auxiliary window, closes it, as its opener's bindings do; nil for any other
  /// window, which a script cannot close.
  var closesWindow: (@MainActor () -> Void)?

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

  /// The `script` element whose script is running, which `document.currentScript` names.
  var currentScript: NodeID?

  /// The `link` elements connected to the document when the bindings last looked.
  var connectedLinks: Set<NodeID> = []

  /// Whether a script has met a `link` element. Until one has, a mutation does not look for
  /// links it connected.
  var mayHaveInsertedLinks = false

  private var nodes: [NodeID] = []
  private var handles: [NodeID: Int] = [:]

  /// The handles of the `Attr` nodes the scripts have met.
  let attributeHandles = AttributeHandles()

  /// The binding scripts, in the order they run: an interface comes after the one it
  /// inherits from and the mixins it includes.
  static let scripts = [
    "Interfaces",
    "WindowProxy",
    "HostTasks",
    "UTF8",
    "ByteStrings",
    "TextDecoder",
    "TextEncoder",
    "DOMException",
    "Base64",
    "DOMStringMap",
    "DOMTokenList",
    "Event",
    "MessageEvent",
    "PageTransitionEvent",
    "ProgressEvent",
    "UIEvent",
    "MouseEvent",
    "SubmitEvent",
    "SecurityPolicyViolationEvent",
    "EventTarget",
    "XMLHttpRequestEventTarget",
    "Node",
    "NodeList",
    "ParentNode",
    "ChildNode",
    "CharacterData",
    "Element",
    "HTMLHyperlinkElementUtils",
    "HTMLAnchorElement",
    "HTMLAreaElement",
    "HTMLBaseElement",
    "HTMLCanvasElement",
    "HTMLIFrameElement",
    "HTMLImageElement",
    "HTMLLinkElement",
    "HTMLMediaElement",
    "HTMLScriptElement",
    "HTMLTemplateElement",
    "Document",
    "HTMLAllCollection",
    "Attr",
    "NodeAttributeArguments",
    "DOMImplementation",
    "NodeIterator",
    "TreeWalker",
    "Range",
    "DOMParser",
    "CSSStyleDeclaration",
    "CSS",
    "Window",
    "EventHandlers",
    "UnloadDocument",
    "Performance",
    "Location",
    "WindowOpen",
    "Timers",
    "AbortSignal",
    "QueuingStrategy",
    "ReadableStream",
    "ReadableByteStream",
    "WritableStream",
    "TransformStream",
    "TextDecoderStream",
    "TextEncoderStream",
    "Blob",
    "FileList",
    "FileReader",
    "InputValueSanitization",
    "FormEntryList",
    "FormData",
    "FormDataEvent",
    "HTMLFormElement",
    "Activation",
    "Forms",
    "URLSearchParams",
    "URL",
    "BlobURLStore",
    "URLPattern",
    "MIMEType",
    "Multipart",
    "Headers",
    "Body",
    "Response",
    "Request",
    "Fetch",
    "FetchLater",
    "Navigator",
    "EventSource",
    "CloseEvent",
    "WebSocket",
    "XMLHttpRequest",
    "CookieStore",
    "DocumentCookie",
    "StructuredClone",
    "WindowPostMessage",
    "Sanitizer",
    "HTMLParsingMethods",
    // After every interface with an injection sink, which it wraps.
    "TrustedTypes",
    "TrustedTypesSinks",
  ]

  init(host: DocumentHost, context: JSContext, childWindows: ChildWindows) {
    self.host = host
    self.context = context
    self.childWindows = childWindows
    native = JSValue(newObjectIn: context)
    shared = JSValue(newObjectIn: context)
  }

  /// Defines the native functions, then runs the binding scripts.
  func install() {
    installTreeFunctions()
    installNodeComparisonFunctions()
    installRangeFunctions()
    installElementFunctions()
    installNamespacedAttributeFunctions()
    installAttributeNodeFunctions()
    installQueryFunctions()
    installMutationFunctions()
    installScriptFunctions()
    installFrameFunctions()
    installAuxiliaryWindowFunctions()
    installImageFunctions()
    installCanvasFunctions()
    installMediaFunctions()
    installStyleSheetLinkFunctions()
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
    installCookieStoreFunctions()
    installDocumentCookieFunctions()
    installDocumentPropertyFunctions()
    installDocumentNodeFunctions()
    installDOMImplementationFunctions()
    installSanitizerFunctions()
    installTrustedTypesFunctions()
    installWebSocketFunctions()
    for name in Self.scripts {
      runBindingScript(named: name)
    }
  }

  /// Called before each page script runs: gives the iframes the parser inserted their
  /// windows, and brings the window's named elements up to date.
  func willRunScript() {
    markParserInsertedScriptsStarted()
    markParserInsertedLinksConnected()
    updateParserInsertedFrames()
    shared.invokeMethod("refreshNamedElements", withArguments: [])
  }

  /// Reports a page script's uncaught exception: an `error` event at the window. The
  /// console is left to whoever ran the script, who gets the exception thrown.
  func report(_ exception: JSValue) {
    shared.invokeMethod("reportException", withArguments: [exception, true])
  }

  func handle(for node: NodeID) -> Int {
    if let handle = handles[node] { return handle }
    nodes.append(node)
    handles[node] = nodes.count - 1
    return nodes.count - 1
  }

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

  private func value(of result: NativeResult) -> JSValue {
    switch result {
    case .attribute(let attribute):
      attribute.map { JSValue(int32: Int32(attributeHandles.handle(for: $0)), in: context) } ?? null
    case .boolean(let boolean): JSValue(bool: boolean, in: context)
    case .node(let node): node.map { JSValue(int32: Int32(handle(for: $0)), in: context) } ?? null
    case .nodes(let nodes): JSValue(object: nodes.map { handle(for: $0) }, in: context)
    case .nothing: JSValue(undefinedIn: context)
    case .number(let number): JSValue(int32: Int32(clamping: number), in: context)
    case .object(let object): object.map { JSValue(object: $0, in: context) } ?? null
    case .range(let range, let node):
      JSValue(
        object: [
          handle(for: range.start.node), range.start.offset, handle(for: range.end.node),
          range.end.offset, node.map { handle(for: $0) } ?? NSNull(),
        ] as [Any], in: context)
    case .string(let string): string.map { JSValue(object: $0, in: context) } ?? null
    case .strings(let strings): JSValue(object: strings, in: context)
    }
  }

  private var null: JSValue { JSValue(nullIn: context) }

  private func throwDOMException(_ error: DOMError) {
    let exception = shared.invokeMethod(
      "makeDOMException", withArguments: [error.exceptionName, error.exceptionName])
    context.exception = exception
  }

  private func runBindingScript(named name: String) {
    guard
      let url = Bundle.module.url(forResource: name, withExtension: "js", subdirectory: "Bindings"),
      let source = try? String(contentsOf: url, encoding: .utf8)
    else { preconditionFailure("No binding script \(name).js") }
    let function = context.evaluateScript(source, withSourceURL: url)
    _ = function?.call(withArguments: [native, shared])
  }
}
