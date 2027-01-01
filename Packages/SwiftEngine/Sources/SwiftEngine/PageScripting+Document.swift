import DocumentCookies
import PageStyle
import ScriptEngineInterface

extension PageScripting {
  /// What a page's scripts reach their document through: its tree, its selectors, its computed
  /// style as the page is rendered, `element.style`, its timers, and its cookies.
  ///
  /// It has no URL parser (#1450), `fetch()` (#4099), or loader for
  /// the scripts and frames its scripts insert, so their classes and events are missing.
  func documentHost(
    policy: DocumentInlinePolicy, computedStyle: PageComputedStyle, timers: PageTimers
  ) -> DocumentHost {
    DocumentHost(
      selectors: PageSelectors(),
      computedStyle: computedStyle,
      timers: timers,
      documentCookies: cookieStore.map(StoredDocumentCookies.init),
      styleDeclarations: PageStyleDeclarations(),
      eventHandlerAttributes: EventHandlerPolicy(policy: policy)
    )
  }
}
