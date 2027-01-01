import PageStyle
import ScriptEngineInterface
import Style
import Typesetting

extension PageScripting {
  /// What a page's scripts reach their document through: its tree, its selectors, its computed
  /// style as the page is rendered, and `element.style`.
  ///
  /// It has no timers (#2693), `fetch()` or URL parser (#1450), cookies (#2977), or loader for
  /// the scripts and frames its scripts insert, so their classes and events are missing.
  func documentHost(policy: DocumentInlinePolicy, environment: MediaEnvironment) -> DocumentHost {
    DocumentHost(
      selectors: PageSelectors(),
      computedStyle: PageComputedStyle(
        environment: environment, policy: policy, textMeasurer: textMeasurer),
      styleDeclarations: PageStyleDeclarations(),
      eventHandlerAttributes: EventHandlerPolicy(policy: policy)
    )
  }
}
