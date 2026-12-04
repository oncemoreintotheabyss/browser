extension EventLoopContext where Engine: ~Copyable {
  /// `requestAnimationFrame(callback)` on `document`'s window
  /// (https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#dom-animationframeprovider-requestanimationframe).
  /// Returns the handle; 0 if the document is unknown, in which case the loop
  /// keeps nothing.
  public mutating func requestAnimationFrame(
    _ callback: Engine.Callback,
    document: DocumentID
  ) -> UInt32 {
    documents[document]?.animationFrameCallbacks.request(callback) ?? 0
  }

  /// `cancelAnimationFrame(handle)` on `document`'s window
  /// (https://html.spec.whatwg.org/multipage/imagebitmap-and-animations.html#animationframeprovider-cancelanimationframe).
  /// Returns the callback, which the loop no longer holds, so the caller
  /// releases it; nil if there was none.
  public mutating func cancelAnimationFrame(
    _ handle: UInt32,
    document: DocumentID
  ) -> Engine.Callback? {
    documents[document]?.animationFrameCallbacks.remove(handle)
  }

  /// Whether `document`'s map of animation frame callbacks is not empty.
  public func hasAnimationFrameCallbacks(_ document: DocumentID) -> Bool {
    !(documents[document]?.animationFrameCallbacks.isEmpty ?? true)
  }

  /// Whether any document of the loop has animation frame callbacks, so a
  /// host should provide a rendering opportunity.
  public var hasAnimationFrameCallbacks: Bool {
    documents.values.contains { !$0.animationFrameCallbacks.isEmpty }
  }
}
