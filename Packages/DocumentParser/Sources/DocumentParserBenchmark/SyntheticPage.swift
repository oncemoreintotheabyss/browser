/// A page-shaped document of a given size, made of the markup real pages are made of: a head
/// with metadata and a stylesheet, then repeated articles with headings, paragraphs of
/// inline markup and character references, lists, a table, a form, an inline SVG icon, and
/// comments. The same size always gives the same text.
enum SyntheticPage {
  static func make(bytes: Int) -> String {
    var page = head
    var index = 0
    while page.utf8.count < bytes {
      page += article(index)
      index += 1
    }
    return page + "</main><footer><p>&copy; 2026 Example</p></footer></body></html>\n"
  }

  static let head = """
    <!DOCTYPE html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>A long page &mdash; Example</title>
    <link rel="stylesheet" href="/style.css">
    <style>body { font: 16px/1.5 system-ui; } .card > h2 { margin: 0 }</style>
    <script>window.analytics = window.analytics || [];</script>
    </head>
    <body class="page home">
    <header><nav><ul><li><a href="/">Home</a></li><li><a href="/about">About</a></li></ul></nav></header>
    <main id="content">

    """

  static func article(_ index: Int) -> String {
    """
    <!-- article \(index) -->
    <article class="card" id="article-\(index)" data-index="\(index)">
    <h2><a href="/articles/\(index)">Article number \(index)</a></h2>
    <p class="byline">By <span class="author">A. Writer</span> on <time datetime="2026-12-03">3 December</time></p>
    <p>Lorem ipsum dolor sit amet, <em>consectetur</em> adipiscing elit, sed do eiusmod tempor \
    incididunt ut labore et dolore <strong>magna aliqua</strong>. Ut enim ad minim veniam &amp; \
    quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat.
    <p>Duis aute irure dolor in <a href="https://example.com/\(index)" rel="nofollow">reprehenderit</a> \
    in voluptate velit esse cillum dolore eu fugiat nulla pariatur&hellip; Excepteur sint occaecat.
    <ul class="tags"><li>one<li>two<li>three</ul>
    <table class="stats"><thead><tr><th>Key<th>Value</thead>
    <tr><td>views<td>\(index * 37)<tr><td>likes<td>\(index * 3)</table>
    <form action="/comment" method="post"><label>Comment <input name="text" type="text"></label>\
    <select name="rating"><option>1<option selected>2<option>3</select><button>Send</button></form>
    <svg class="icon" viewBox="0 0 16 16" width="16" height="16"><path d="M0 0h16v16H0z"/></svg>
    <img src="/images/\(index).jpg" alt="A picture" loading="lazy"><br>
    </article>

    """
  }
}
