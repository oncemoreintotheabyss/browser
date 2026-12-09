#if os(macOS)
  public import SwiftUI

  /// The Downloads window, one per app, which Show Downloads opens or
  /// brings to the front: every download since launch, newest first.
  public struct DownloadsWindow: Scene {
    /// The identifier of the window, which ``BrowserCommands`` opens.
    static let sceneID = "downloads"

    private let model: BrowserModel

    public init(model: BrowserModel) {
      self.model = model
    }

    public var body: some Scene {
      Window("Downloads", id: Self.sceneID) {
        DownloadListView(list: model.downloads)
          .frame(minWidth: 360, idealWidth: 420, minHeight: 240, idealHeight: 400)
      }
      .restorationBehavior(.disabled)
      .commandsRemoved()
    }
  }
#endif
