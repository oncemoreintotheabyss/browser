import ArticleExtraction
public import Foundation
import WebURL

/// The page Reader mode shows in place of another: only its article.
public enum ReaderPage {
  /// The article of the page `html`, which came from `url`, as an HTML document of its own,
  /// or nil when the page has none. It is meant to be shown with `url` as its address.
  ///
  /// `locale` and `timeZone` are the reader's, for the date.
  @concurrent
  public static func html(
    forArticleIn html: String, from url: URL, font: ReaderFont, locale: Locale = .current,
    timeZone: TimeZone = .current
  ) async -> String? {
    guard let address = WebURL(url.absoluteString),
      let article = Article(extractedFrom: html, url: address)
    else { return nil }

    var document = ReaderDocument(font: font)
    document.setLanguage(article.language, direction: article.direction)
    document.addHeader(
      of: article,
      date: article.publishedTime.map { published in
        PublishedDate(published).text(locale: locale, timeZone: timeZone)
      })
    document.addContent(article.content)
    return document.html
  }
}
