import DOM

/// One `script` element a script inserted, which the engine hands the page's
/// ``ScriptElementLoading`` as the element becomes connected.
///
/// The page reads the element's attributes from its host's tree to decide whether it runs,
/// runs an inline script's text or a fetched external one with ``run(_:)``, and fires the
/// element's `load` with ``fireLoad()`` or its `error` with ``fireError()``, each as a task.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#prepare-the-script-element
@MainActor
public final class ScriptElementPreparation {
  /// The `script` element.
  public let element: NodeID

  /// The element's `src` parsed against its document's base URL; nil when it has no `src`,
  /// or when the value does not parse.
  public let sourceURL: String?

  /// The text an inline script runs, and Content Security Policy checks, when it is not the
  /// element's child text content: what the default Trusted Types policy made of it. Nil
  /// when the element runs its child text content.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#prepare-the-script-text
  public let sourceText: String?

  /// The blob a `blob:` ``sourceURL`` named when the engine parsed it, which the page puts on
  /// the request it makes, or nil: a URL whose blob was never made or was revoked names none.
  ///
  /// https://url.spec.whatwg.org/#concept-url-blob-entry
  public let blobURLEntry: ResourceBlob?

  private let runner: @MainActor (ScriptSource) -> Void
  private let finisher: @MainActor (Bool) -> Void

  public init(
    element: NodeID,
    sourceURL: String?,
    sourceText: String? = nil,
    blobURLEntry: ResourceBlob? = nil,
    run: @escaping @MainActor (ScriptSource) -> Void,
    finish: @escaping @MainActor (Bool) -> Void
  ) {
    self.element = element
    self.sourceURL = sourceURL
    self.sourceText = sourceText
    self.blobURLEntry = blobURLEntry
    runner = run
    finisher = finish
  }

  /// Runs `script` in the element's realm, as "execute the script element" does: an uncaught
  /// exception is reported at its window, not thrown.
  ///
  /// https://html.spec.whatwg.org/multipage/scripting.html#execute-the-script-element
  public func run(_ script: ScriptSource) { runner(script) }

  /// Fires `load` at the element: its external script loaded and ran.
  public func fireLoad() { finisher(true) }

  /// Fires `error` at the element: its script could not be fetched, or its `src` is empty or
  /// does not parse.
  public func fireError() { finisher(false) }
}
