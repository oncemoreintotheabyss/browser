# The shipped search providers are DuckDuckGo's HTML search, Bing (`https://www.bing.com/search?q={searchTerms}`), and Brave Search (`https://search.brave.com/search?q={searchTerms}`)

Each was checked on 2026-12-03 with a plain GET of the template for "swift programming language": each answered 200 with a page of results that named swift.org.
Rejected after the same check: Google (answers with a script-only page that has no results without JavaScript), Ecosia (403), Startpage and Mojeek (a captcha page).
A browser with JavaScript would get Google results, but the list is meant to work for a GET, as the Swift engine will do.
