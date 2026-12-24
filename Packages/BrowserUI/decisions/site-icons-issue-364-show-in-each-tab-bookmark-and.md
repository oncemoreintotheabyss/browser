# Site icons (issue 364) show in each tab, bookmark, and history row (`SiteIconView`, a letter while there is none)

`SiteIcons`, one per `BrowserModel` and put in the environment of every browser and library window, holds them decoded and keyed by host: each tab follows its page's `icon` (`watchIcons`) and hands it over, saved to the store only when the tab records history (so a private window will keep none); a row loads its site's saved icon once per launch.
Decoded once with ImageIO to at most 64 pixels (`SiteIconDecoder`), the largest frame of an ICO, and drawn at 16 points, so one image serves 1x to 3x displays.
A tab shows its site's icon rather than its own page's, the same as bookmarks and history.
The letter is the domain's first letter or digit in a square (`SitePlaceholderSymbol`), without a leading `www.`; other subdomains count, so news.example.com shows N.
Rejected: the registrable domain's letter, which needs the public suffix list from `Cookies`.
A page with no such letter keeps the globe: a blank tab, a local file, an IPv6 address, or an international domain, whose encoded form always starts with `xn--`.
`BrowserData`'s `MatchText` also strips `www.`, along with the scheme, but is internal to that package; sharing it would widen the contract for one line.
Rejected: decoding in each view's body (every redraw would decode again) and a `CGImage` per page.
