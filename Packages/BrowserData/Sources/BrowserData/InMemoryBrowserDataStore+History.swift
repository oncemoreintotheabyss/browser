public import Foundation

extension InMemoryBrowserDataStore: HistoryStore {
  @discardableResult
  public func recordVisit(url: URL, title: String, at date: Date) -> HistoryVisit {
    var page = pages[url] ?? PageRecord(title: title, visitCount: 0, lastVisitedAt: date)
    page.visitCount += 1
    page.lastVisitedAt = max(page.lastVisitedAt, date)
    if !title.isEmpty {
      page.title = title
    }
    pages[url] = page

    let visit = VisitRecord(id: nextVisitID, url: url, visitedAt: date)
    nextVisitID += 1
    visits.append(visit)

    return historyVisit(for: visit)
  }

  public func updateTitle(_ title: String, for url: URL) {
    pages[url]?.title = title
  }

  public func recentVisits(limit: Int) -> [HistoryVisit] {
    newestFirst(visits).prefix(limit).map(historyVisit(for:))
  }

  public func visits(matching text: String, limit: Int) -> [HistoryVisit] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let matching = visits.filter { isPage(at: $0.url, matching: matchText) }
    return newestFirst(matching).prefix(limit).map(historyVisit(for:))
  }

  public func mostVisitedPages(limit: Int) -> [VisitedPage] {
    Array(mostVisitedFirst(allPages).prefix(limit))
  }

  public func suggestedPages(matching text: String, limit: Int) -> [VisitedPage] {
    let matchText = MatchText(text: text)
    guard !matchText.isEmpty else { return [] }

    let prefix = matchText.addressPrefix
    let matching = allPages.filter { isPage(at: $0.url, matching: matchText) }
    let startingWithText = matching.filter { MatchText.addressKey(for: $0.url).hasPrefix(prefix) }
    let containingText = matching.filter { !MatchText.addressKey(for: $0.url).hasPrefix(prefix) }

    let suggestions = mostVisitedFirst(startingWithText) + mostVisitedFirst(containingText)
    return Array(suggestions.prefix(limit))
  }

  public func deleteVisit(id: HistoryVisit.ID) {
    guard let visit = visits.first(where: { $0.id == id }) else { return }

    visits.removeAll { $0.id == id }
    recount(visit.url)
  }

  public func deleteVisits(in range: Range<Date>) {
    let urls = Set(visits.filter { range.contains($0.visitedAt) }.map(\.url))
    visits.removeAll { range.contains($0.visitedAt) }
    urls.forEach(recount)
    deleteUnusedIcons()
  }

  public func deleteAllVisits() {
    visits.removeAll()
    pages.removeAll()
    deleteUnusedIcons()
  }

  private var allPages: [VisitedPage] {
    pages.map { url, page in
      VisitedPage(
        url: url,
        title: page.title,
        visitCount: page.visitCount,
        lastVisitedAt: page.lastVisitedAt
      )
    }
  }

  private func isPage(at url: URL, matching matchText: MatchText) -> Bool {
    matchText.isFound(in: url.absoluteString) || matchText.isFound(in: pages[url]?.title ?? "")
  }

  /// Brings a page's count and last visit up to date with its visits, and
  /// forgets it when it has none left.
  private func recount(_ url: URL) {
    let remaining = visits.filter { $0.url == url }
    guard let last = remaining.map(\.visitedAt).max() else {
      pages[url] = nil
      return
    }

    pages[url]?.visitCount = remaining.count
    pages[url]?.lastVisitedAt = last
  }

  private func historyVisit(for visit: VisitRecord) -> HistoryVisit {
    HistoryVisit(
      id: visit.id,
      url: visit.url,
      title: pages[visit.url]?.title ?? "",
      visitedAt: visit.visitedAt
    )
  }

  private func newestFirst(_ visits: [VisitRecord]) -> [VisitRecord] {
    visits.sorted { ($0.visitedAt, $0.id) > ($1.visitedAt, $1.id) }
  }

  private func mostVisitedFirst(_ pages: [VisitedPage]) -> [VisitedPage] {
    pages.sorted { first, second in
      if first.visitCount != second.visitCount { return first.visitCount > second.visitCount }
      if first.lastVisitedAt != second.lastVisitedAt {
        return first.lastVisitedAt > second.lastVisitedAt
      }
      return first.url.absoluteString < second.url.absoluteString
    }
  }
}
