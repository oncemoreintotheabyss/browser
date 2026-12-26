/// What a page says about its article outside the article's own text.
///
/// A page often says the same thing in several places, and not always the same way.
/// `decisions/which-metadata-wins.md` says which place is believed, and why.
struct PageMetadata {
  var byline: String?
  var excerpt: String?
  var publishedTime: String?
  var siteName: String?
  var title: String?

  init(of page: Page) {
    let documentTitle = DocumentTitle(of: page)
    let elements = MetaElements(of: page)
    let structured = StructuredArticle(of: page, documentTitle: documentTitle)

    byline = structured?.author ?? elements.author
    excerpt = structured?.description ?? elements.description
    publishedTime = structured?.datePublished ?? elements.publishedTime
    siteName = structured?.publisher ?? elements.siteName
    title = structured?.title ?? elements.title ?? documentTitle.withoutSiteName
  }
}
