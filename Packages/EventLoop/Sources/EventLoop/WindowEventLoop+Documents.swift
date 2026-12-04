extension WindowEventLoop where Engine: ~Copyable {
  /// Forgets `document` when it is destroyed: removes its tasks without
  /// running them, as "destroy a document" does
  /// (https://html.spec.whatwg.org/multipage/document-lifecycle.html#destroy-a-document),
  /// stops its timers, drops its animation frame callbacks, and releases
  /// every callback the loop held for it.
  public mutating func discard(_ document: DocumentID) {
    context.taskQueues.removeAll(document: document)
    context.pendingTimeouts.removeAll { $0.document == document }
    guard var state = context.documents.removeValue(forKey: document) else { return }
    context.documentsInOrder.removeAll { $0 == document }
    for id in state.timers.keys.sorted() {
      if let record = state.timers[id] {
        engine.release(record.handler)
      }
    }
    for callback in state.animationFrameCallbacks.removeAll() {
      engine.release(callback)
    }
  }
}
