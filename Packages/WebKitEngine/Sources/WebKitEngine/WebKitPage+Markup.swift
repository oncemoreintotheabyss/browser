import EngineInterface

extension WebKitPage {
  /// The live document's markup, read out of its scripts' reach. WebKit also
  /// makes documents to show images, text, and PDFs in, which say so in
  /// their content type.
  func markup() async -> String? {
    guard currentURL != nil else { return nil }

    let script = """
      const isPage = ['text/html', 'application/xhtml+xml'].includes(document.contentType);
      return isPage ? document.documentElement?.outerHTML : null;
      """
    return await callScript(script, [:]) as? String
  }
}
