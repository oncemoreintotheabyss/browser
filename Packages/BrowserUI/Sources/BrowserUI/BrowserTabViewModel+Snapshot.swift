import CoreGraphics

extension BrowserTabViewModel {
  /// The part of the page a snapshot shows: the top of it, as much as a
  /// tablet in portrait shows. The landscape thumbnails crop its top.
  static let snapshotRegion = CGRect(x: 0, y: 0, width: 1024, height: 1366)

  /// How many pixels wide a snapshot is: enough for the widest thumbnail
  /// at 2x.
  static let snapshotWidth = 400.0

  /// Takes a new snapshot of the top of the page, keeping the last one when
  /// the page has nothing to show, or went to another address meanwhile, so
  /// that ``snapshotURL`` always says what the snapshot is of.
  func refreshSnapshot() async {
    let page = page
    let url = page.currentURL
    guard let image = await page.snapshot(of: Self.snapshotRegion, width: Self.snapshotWidth),
      page.currentURL == url
    else { return }

    snapshot = image
    snapshotURL = url
  }
}
