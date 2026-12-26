# A section front is not an article

The front page of a news site's section, or of a blog, announces other pages and has no text of its own to read.
Such a page gives no article, so Reader mode offers nothing there.

Mozilla's `nytimes-5` is one, and expects its summaries as an article.
We chose not to support that, so all its checks fail: with no article there is no title, language, or date to compare.

The rule that tells such a page apart is in [how the article is found](how-the-article-is-found.md).
