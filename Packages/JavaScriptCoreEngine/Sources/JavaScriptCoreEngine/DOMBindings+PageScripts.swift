import JavaScriptCore

/// What the bindings do around each page script the realm runs.
extension DOMBindings {
  /// Called before each page script runs: gives the iframes the parser inserted their
  /// windows, hides the nonces of the elements it inserted, checks their event handler
  /// content attributes and inline styles, and brings the window's named elements up to date.
  func willRunScript() {
    markParserInsertedScriptsStarted()
    markParserInsertedLinksConnected()
    updateParserInsertedFrames()
    hideConnectedNonces()
    readParserEventHandlerAttributes()
    updateInlineStyles(isParserInserted: true)
    shared.invokeMethod("refreshNamedElements", withArguments: [])
  }

  /// Reports a page script's uncaught exception: an `error` event at the window. The
  /// console is left to whoever ran the script, who gets the exception thrown.
  func report(_ exception: JSValue) {
    shared.invokeMethod("reportException", withArguments: [exception, true])
  }
}
