import DocumentLoader
import EngineInterface

extension SwiftPage {
  /// Fetches the icon of a document just shown, replacing any fetch still
  /// under way for an earlier one. The previous icon stays until this one
  /// is known, so a page of the same site does not flash an empty icon.
  func loadIcon(of document: LoadedDocument) {
    iconLoad?.cancel()
    let fetcher = IconFetcher(transport: fetcher.transport)
    iconLoad = Task { [weak self] in
      let icon = await fetcher.icon(for: document)
      guard !Task.isCancelled else { return }

      self?.icon = icon
    }
  }
}
