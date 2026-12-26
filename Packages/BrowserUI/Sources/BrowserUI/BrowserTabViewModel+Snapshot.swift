import CoreGraphics

extension BrowserTabViewModel {
  /// The part of the page a snapshot shows: the top of it, as much as a
  /// tablet in portrait shows. The landscape thumbnails crop its top.
  static let snapshotRegion = CGRect(x: 0, y: 0, width: 1024, height: 1366)

  /// How many pixels wide a snapshot is: enough for the widest thumbnail
  /// at 2x.
  static let snapshotWidth = 400.0

  /// The page a snapshot would be of, once it has loaded: a new one is due
  /// each time this changes to a page.
  var snapshotSubject: ObjectIdentifier? {
    guard !page.isLoading, !shownPage.isLoading else { return nil }

    return ObjectIdentifier(shownPage)
  }

  /// Takes a new snapshot of the top of the page, or of its article, keeping the last one when
  /// the page has nothing to show, or went to another address meanwhile, so
  /// that ``snapshotURL`` always says what the snapshot is of.
  func refreshSnapshot() async {
    let shown = shownPage
    let url = page.currentURL
    guard let image = await shown.snapshot(of: Self.snapshotRegion, width: Self.snapshotWidth),
      page.currentURL == url, shown === shownPage
    else { return }

    snapshot = image
    snapshotURL = url
  }
}
