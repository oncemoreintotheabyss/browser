public import SwiftUI
import UniformTypeIdentifiers

/// The contents of one browser window: the selected tab, and the way to the
/// others (drawers beside it on macOS, a bar of tabs above it elsewhere).
///
/// This is the package's root view. The app shows one per window, in a
/// `WindowGroup` whose identifier is ``sceneID``, so that a window can open
/// the others a restored session needs. When that group presents a `UUID`
/// per window (`WindowGroup(id:for:)`), pass its binding as `windowID`: the
/// window sets it to its own identity, and the Bookmarks and History windows
/// can then bring it forward.
public struct BrowserWindow: View {
  /// The identifier the app gives the `WindowGroup` of browser windows.
  public static let sceneID = "browser-window"

  private let model: BrowserModel
  private let windowID: Binding<UUID?>?

  /// Made when the window first appears rather than in `init`, so that
  /// SwiftUI re-creating this view's value never makes a second set of tabs.
  @State private var viewModel: BrowserWindowViewModel?

  @Environment(\.appearsActive) private var appearsActive
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openWindow) private var openWindow
  @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows

  public init(model: BrowserModel) {
    self.model = model
    windowID = nil
  }

  /// - Parameter windowID: The value the window's scene presents, which
  ///   this window sets to its own identity once it opens.
  public init(model: BrowserModel, windowID: Binding<UUID?>) {
    self.model = model
    self.windowID = windowID
  }

  public var body: some View {
    Group {
      if let viewModel {
        tabs(of: viewModel)
          .sheet(item: signIn(in: viewModel)) { request in
            SignInSheet(request: request) { model.signIns.answer($0) }
          }
          .focusedSceneValue(viewModel)
          .onChange(of: viewModel.hasNoTabsLeft, closeWhenNoTabsAreLeft)
          .onChange(of: appearsActive, initial: true) {
            if appearsActive {
              model.windowCameToFront(viewModel)
            }
          }
          .onDisappear {
            model.closeWindow(viewModel)
          }
          .sheet(item: Bindable(viewModel).presentedSheet) { sheet in
            sheetContent(sheet, in: viewModel)
          }
          .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first, url.isFileURL else { return false }
            viewModel.openFile(url)
            return true
          }
      } else {
        Color.clear
      }
    }
    // Outside the chain that carries the sheets, which can keep a file
    // importer from presenting.
    .fileImporter(
      isPresented: isChoosingFile,
      allowedContentTypes: [.html, .plainText, .image, .svg]
    ) { result in
      if case .success(let url) = result {
        viewModel?.openFile(url)
      }
    }
    .task(openFirstTabs)
    .environment(model.siteIcons)
    .environment(\.flaggedPageCover, model.settings.flaggedPageCover)
  }

  /// Whether the window is asking which file to open.
  private var isChoosingFile: Binding<Bool> {
    Binding(
      get: { viewModel?.isChoosingFile ?? false },
      set: { viewModel?.isChoosingFile = $0 }
    )
  }

  /// The selected tab and the way to the others: on macOS the drawers beside
  /// it and the address capsule over it; elsewhere a bar of tabs above it.
  @ViewBuilder
  private func tabs(of viewModel: BrowserWindowViewModel) -> some View {
    #if os(macOS)
      DrawerColumns(
        window: viewModel,
        actions: PageActions(window: viewModel, model: model),
        settings: model.settings.drawers
      ) {
        selectedTab(of: viewModel)
      }
    #else
      selectedTab(of: viewModel)
        .safeAreaBar(edge: .top) {
          TabBar(viewModel: viewModel)
        }
    #endif
  }

  /// The selected tab. Each tab is a distinct view, so that one tab's focus
  /// and text selection never carry over to another.
  @ViewBuilder
  private func selectedTab(of viewModel: BrowserWindowViewModel) -> some View {
    if let tab = viewModel.selectedTab {
      BrowserTab(
        viewModel: tab,
        engineChoices: viewModel.offersEngineChoice ? viewModel.engines : [],
        unflag: { Task { await PageActions(window: viewModel, model: model).toggle(.flag) } }
      )
      .id(tab.id)
    } else {
      Color.clear
    }
  }

  /// The proxy sign-in to show, in the browser window in front only (the
  /// first window when none has come to front yet). The sheet answers it
  /// itself, so dismissing it sets nothing.
  private func signIn(in viewModel: BrowserWindowViewModel) -> Binding<SignInRequest?> {
    Binding(
      get: {
        let front = model.frontmostWindow ?? model.windows.first
        return front === viewModel ? model.signIns.current : nil
      },
      set: { _ in }
    )
  }

  @ViewBuilder
  private func sheetContent(_ sheet: BrowserSheet, in viewModel: BrowserWindowViewModel)
    -> some View
  {
    switch sheet {
    case .bookmarks: LibrarySheet(model: model, window: viewModel, section: .bookmarks)
    case .downloads: DownloadsSheet(list: model.downloads)
    case .history: LibrarySheet(model: model, window: viewModel, section: .history)
    case .likes: LibrarySheet(model: model, window: viewModel, section: .likes)
    case .readLater: LibrarySheet(model: model, window: viewModel, section: .readLater)
    case .settings: SettingsSheet(model: model)
    }
  }

  /// Once the store has been read, opens this window's tabs: a restored
  /// window's, or one at the home page. The first window to open also opens
  /// a window for each other saved window.
  private func openFirstTabs() async {
    await model.load()
    guard viewModel == nil else { return }

    let window = model.openWindow()
    viewModel = window
    if let windowID {
      windowID.wrappedValue = window.id
      window.isPresentedByID = true
    }
    guard supportsMultipleWindows else { return }

    for _ in 0..<model.takeWindowsToOpen() {
      openWindow(id: Self.sceneID)
    }
  }

  /// Closing the last tab closes the window. Where a window cannot be
  /// closed, as on an iPhone, it gets a new empty tab instead.
  private func closeWhenNoTabsAreLeft() {
    guard let viewModel, viewModel.hasNoTabsLeft else { return }
    guard supportsMultipleWindows else {
      viewModel.openTab()
      return
    }

    model.closeWindow(viewModel)
    dismiss()
  }
}
