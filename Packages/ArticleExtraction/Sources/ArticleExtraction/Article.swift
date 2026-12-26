import WebURL

/// The article of a web page, taken out of the page around it: what Reader mode shows and
/// Archive keeps.
///
/// Every part but `content` and `excerpt` is nil when the page does not state it.
public struct Article: Hashable, Sendable {
  /// Who wrote it, as the page puts it, such as `Jane Doe, John Roe`.
  public var byline: String?

  /// The article itself, as HTML. Its addresses are absolute, but for links into itself.
  public var content: String

  /// The writing direction the page gives the article.
  public var direction: Direction?

  /// What it is about: what the page says, or else the article's first paragraph.
  public var excerpt: String?

  /// The article's language as the page states it: a BCP 47 tag, such as `en-US`, when the
  /// page is right.
  public var language: String?

  /// When it was published, as the page states it. Usually an ISO 8601 date or time, but
  /// pages also write dates in other ways, so it is not read as one here.
  public var publishedTime: String?

  /// The name of the site or publication it is on.
  public var siteName: String?

  public var title: String?

  public init(
    byline: String? = nil, content: String, direction: Direction? = nil, excerpt: String? = nil,
    language: String? = nil, publishedTime: String? = nil, siteName: String? = nil,
    title: String? = nil
  ) {
    self.byline = byline
    self.content = content
    self.direction = direction
    self.excerpt = excerpt
    self.language = language
    self.publishedTime = publishedTime
    self.siteName = siteName
    self.title = title
  }

  /// The article of the page `html`, which came from `url`, or nil when the page has none.
  ///
  /// It works from the HTML alone and runs no JavaScript.
  public init?(extractedFrom html: String, url: WebURL) {
    var page = Page(html: html, url: url)
    let metadata = PageMetadata(of: page)
    page.removeHiddenElements()
    let markedAuthor = BylineFinder(page: page).firstMarkedAuthor
    page.removeClutter()
    guard let body = page.body,
      let found = ArticleFinder.parts(of: body, in: page.tree.dom),
      !page.isListOfStories(found, in: body)
    else { return nil }
    let parts = page.removeStoryLists(from: found, in: body)
    guard let first = parts.first else { return nil }
    let byline = page.takeByline(of: parts, stated: metadata.byline) ?? markedAuthor
    let opening = page.opening(of: parts, metadata: metadata)
    page.removeRepeatedTitle(metadata.title, from: opening + parts)
    let direction = page.direction(of: first)
    let language = page.language(of: first)
    let article = page.gather(opening + parts)
    page.cleanUp(article)
    self.init(
      byline: byline,
      content: page.tree.serializeHTMLFragment(of: article),
      direction: direction,
      excerpt: metadata.excerpt ?? page.firstParagraph(of: article),
      language: language,
      publishedTime: metadata.publishedTime,
      siteName: metadata.siteName,
      title: metadata.title
    )
  }
}
