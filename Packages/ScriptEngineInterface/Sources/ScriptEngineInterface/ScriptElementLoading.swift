/// Where a `script` element a script inserts gets its script: the page, which decides whether
/// it runs, fetches it, and runs it, as it does the scripts its parser meets.
///
/// The engine calls ``prepareScript(_:in:)`` when a `script` element that has not already
/// started becomes connected to its document: one a script made and inserted. Scripts the
/// parser inserted, and those `innerHTML` or `DOMParser` made, are already started. The page
/// runs an inline script at once, and an external one once it has fetched it, firing the
/// element's `load` or `error` as a task.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#script-processing-model
@MainActor
public protocol ScriptElementLoading: AnyObject {
  /// Prepares the element `preparation` names, in the document `host` holds.
  func prepareScript(_ preparation: ScriptElementPreparation, in host: DocumentHost)
}
