import DocumentCookies
import DocumentEncodings
import DocumentForms
import DocumentMIMETypes
import DocumentURLs
import PageFetching
import PageStyle
import ScriptEngineInterface

extension PageScripting {
  /// What a page's scripts reach their document through: its tree, its selectors, its computed
  /// style as the page is rendered, `element.style`, its timers, its fetches, its cookies, and
  /// the rules of URLs, headers, forms, MIME types, text encodings, and base64, each from the
  /// package that owns them.
  ///
  /// It has no loader for the scripts and frames its scripts insert, so their events are
  /// missing.
  func documentHost(
    policy: DocumentInlinePolicy, computedStyle: PageComputedStyle, timers: PageTimers,
    fetcher: PageFetcher?
  ) -> DocumentHost {
    DocumentHost(
      selectors: PageSelectors(),
      computedStyle: computedStyle,
      timers: timers,
      headerRules: PageHeaderRules(),
      urls: PageURLs(),
      fetcher: fetcher,
      forms: PageForms(),
      mimeTypes: PageMIMETypes(),
      encodings: PageEncodings(),
      base64: PageBase64(),
      documentCookies: cookieStore.map(StoredDocumentCookies.init),
      styleDeclarations: PageStyleDeclarations(),
      eventHandlerAttributes: EventHandlerPolicy(policy: policy)
    )
  }
}
