import DOM
import Infra

/// The words in an element's class and ID, which often say what the element is.
struct ElementNames {
  private let words: Set<String>
  private let wholeWords: Set<String>

  init(of element: NodeID, in dom: DOMTree) {
    let names = ["class", "id"].compactMap { dom.attribute($0, of: element) }
    let parts = names.flatMap { $0.split { !$0.isLetter } }.map(String.init)
    wholeWords = Set(parts.map { $0.asciiLowercased() })
    words = wholeWords.union(parts.flatMap(\.camelCaseWords))
  }

  /// Only whole words: a generated name such as `mwAdU` says nothing.
  var sayAdvertisement: Bool { !wholeWords.isDisjoint(with: Self.advertisementWords) }

  var sayClutter: Bool { !words.isDisjoint(with: Self.clutterWords) }

  var sayComments: Bool { !words.isDisjoint(with: Self.commentWords) }

  var sayAuthor: Bool { !words.isDisjoint(with: Self.authorWords) }

  var sayName: Bool { words.contains("name") }

  private static let advertisementWords: Set<String> = [
    "ad", "ads", "advert", "advertisement", "advertising",
  ]

  private static let authorWords: Set<String> = ["author", "byline"]

  /// Seen on boxes that are no part of the article, each on several of the pages looked at.
  /// `relatedposts`, `sharedaddy`, `taboola`, and `teads` are services that put such boxes on pages.
  private static let clutterWords: Set<String> = [
    "modal", "newsletter", "popup", "promo", "related", "relatedposts", "share", "sharedaddy",
    "sharetools", "sharing",
    "social", "sponsored", "subscribe", "taboola", "teads",
  ]

  /// `disqus` is a service that puts comments on pages.
  private static let commentWords: Set<String> = ["comment", "comments", "disqus"]
}

extension String {
  /// The words of a name such as `relatedStories`, in lowercase.
  fileprivate var camelCaseWords: [String] {
    var words: [String] = []
    var wasLowercase = false
    for character in self {
      if words.isEmpty || (character.isUppercase && wasLowercase) { words.append("") }
      words[words.count - 1].append(character)
      wasLowercase = character.isLowercase
    }
    return words.map { $0.asciiLowercased() }
  }
}
