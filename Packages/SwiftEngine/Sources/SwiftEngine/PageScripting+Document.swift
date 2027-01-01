import PageStyle
import ScriptEngineInterface

extension PageScripting {
  /// What a page's scripts reach their document through: its tree, its selectors, its computed
  /// style as the page is rendered, `element.style`, and its timers.
  ///
  /// It has no `fetch()` or URL parser (#1450), cookies (#2977), or loader for
  /// the scripts and frames its scripts insert, so their classes and events are missing.
  func documentHost(
    policy: DocumentInlinePolicy, computedStyle: PageComputedStyle, timers: PageTimers
  ) -> DocumentHost {
    DocumentHost(
      selectors: PageSelectors(),
      computedStyle: computedStyle,
      timers: timers,
      styleDeclarations: PageStyleDeclarations(),
      eventHandlerAttributes: EventHandlerPolicy(policy: policy)
    )
  }
}
