import BrowserData
import EngineInterface
import Foundation
import Observation
import ReaderMode

/// Reader mode: while it is on for the page's address, the page's article,
/// in a second page from the tab's engine, is laid over the page, which
/// stays loaded underneath.
extension BrowserTabViewModel {
  /// The page in view: the article while one shows, else the tab's own.
  /// Find and snapshots are of this one; the address, the title, the
  /// icon, and history stay the tab's own page's.
  var shownPage: any Page {
    reader.article ?? page
  }

  /// Sets how much of the top of the page the window covers.
  func setTopInset(_ inset: Double) {
    page.topInset = inset
    reader.article?.topInset = inset
  }

  /// Shows and removes articles as the tab moves, its page loads, and Reader
  /// mode is switched, from now on.
  func watchReaderMode() {
    reader.watcher?.cancel()
    reader.watcher = Task { [weak self] in
      let states = Observations { [weak self] in self?.readerState }
      for await state in states {
        guard let self, let state else { return }

        follow(state)
      }
    }
  }

  private var readerState: ReaderState {
    let url = pageURL
    return ReaderState(
      place: ReaderState.Place(page: ObjectIdentifier(page), url: url),
      isLoading: page.isLoading,
      isOn: url.map { pageActions?.isOn(.readerMode, forPageAt: $0) ?? false } ?? false,
      font: reader.settings.font)
  }

  /// Every change drops the article being made: it was for how things were.
  /// The one that shows stays while its page loads again.
  private func follow(_ state: ReaderState) {
    reader.making?.cancel()
    if state.place != reader.place {
      reader.place = state.place
      reader.hideNotice()
      showOriginal()
    }
    guard state.isOn, let url = state.place.url else { return showOriginal() }
    guard !state.isLoading else { return }

    reader.hideNotice()
    reader.making = Task { await makeArticle(from: url, for: state) }
  }

  private func makeArticle(from url: URL, for state: ReaderState) async {
    let article = await article(from: url, font: state.font)
    guard !Task.isCancelled, readerState == state else { return }
    guard let article else { return turnOffForLackOfArticle(at: url) }
    guard !reader.isShowing(article) else { return }

    show(article, from: url)
  }

  /// The article of the page as it is now, as a page of its own.
  private func article(from url: URL, font: ReaderSettings.Font) async -> String? {
    guard let markup = await page.markup() else { return nil }

    return await ReaderPage.html(forArticleIn: markup, from: url, font: ReaderFont(font))
  }

  private func show(_ html: String, from url: URL) {
    hideFindBar()
    let article = engine.makePage()
    downloads?.connect(article)
    article.linkFollowed = { [weak self] in self?.load($0) }
    article.topInset = page.topInset
    article.zoom = reader.settings.zoom
    article.load(html: html, baseURL: url)
    reader.show(article, of: html)
  }

  private func showOriginal() {
    guard reader.article != nil else { return }

    hideFindBar()
    reader.removeArticle()
  }

  /// Says that the page has no article, and turns Reader mode off for it.
  private func turnOffForLackOfArticle(at url: URL) {
    showOriginal()
    reader.showNotice()
    // A task of its own, since turning Reader mode off cancels this one.
    Task { [pageActions] in await pageActions?.turnOff(.readerMode, forPageAt: url) }
  }
}
