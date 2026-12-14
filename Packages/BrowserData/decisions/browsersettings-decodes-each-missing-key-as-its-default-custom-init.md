# `BrowserSettings` decodes each missing key as its default (custom `init(from:)`), so settings saved by an older version still load when a setting is added

A `homeURL` saved as `null` stays `nil` (start empty); only a missing key takes the default.
Defaults: home page `https://example.com/` (what the app used before), DuckDuckGo, and restore the last session on launch, because milestone A-5 is "survives a relaunch".
