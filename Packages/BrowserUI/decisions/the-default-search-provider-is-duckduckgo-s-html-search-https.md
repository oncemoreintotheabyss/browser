# The default search provider is DuckDuckGo's HTML search, `https://html.duckduckgo.com/html/?q={searchTerms}`, as the task asked

Checked on 2026-12-03: that URL answers a GET with a results page, and `https://duckduckgo.com/html/?q=…` redirects to it.
Rejected: `https://duckduckgo.com/?q=…` (the script-heavy page; the HTML one is also a page the Swift engine can hope to render early).
