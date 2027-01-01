# The app

The browser application. Packages: `EngineInterface`, `WebKitEngine`, `SwiftEngine`, `BrowserUI`, `BrowserData`, `ReaderMode`, and the Xcode project in `Apps/Browser`. Back to [the system map](SYSTEM.md).

## What works

- **Engines are swappable per tab.** The app talks only to `EngineInterface`: an `Engine` makes `Page`s, and a `Page` has a URL, a title, loading state, back and forward, a failure if navigation failed, and a SwiftUI content view. Two engines are registered: "Swift", the project's own and the default for a new tab, and WebKit.
- **The browser.** Windows and tabs (the engine is chosen per tab), an address bar that searches when the text is not an address (DuckDuckGo, Bing, or Brave Search), menu commands with the usual shortcuts, an error page with retry, history with suggestions as you type, bookmarks, session restore, and a Settings window. On macOS, Bookmarks, Likes, Read Later, and History are windows of their own whose pages open in the browser window last in front (on iOS and iPadOS they are a sheet over the window), and About Browser is a window of its own, so Command-W closes it.
- **The macOS window** is all page under a clear title bar. A text file starts below the window's buttons, with margins at the sides, and scrolls under them. Back, forward, the address field, reload, and new tab are one Liquid Glass capsule floating over the page's bottom-left corner. The tabs are in a drawer beside the page, in seven layouts from small icons to page thumbnails, the page actions in a drawer on the other side; View › Flip Drawers swaps their sides, and Settings chooses the layouts, actions, and colors on offer. A restored window's drawers come back as they were left, and a new window starts with them as they were last left in any window. The tabs drawer scrolls to keep the current tab in view. Dragging a tab moves it among the others, and it closes from a button that shows under the pointer. A site with no icon shows its domain's first letter or emoji instead, and a direct link to a file a symbol for its kind, going by the address alone. The Bookmark action bookmarks the page, Like keeps it with the likes, and Read Later keeps it with the pages to read until it is taken out. Flag hides a page, whatever `#fragment` its address ends in, from whoever flagged it: from then on it is blurred, pixelated, or blank, as Settings says, in the window and in its thumbnail, until they choose Show, which lasts until the tab leaves the page, or Unflag. Its sound and video are held while it is hidden, though sound made with Web Audio can still be heard. Archive Offline only switches on and off so far. iOS and iPadOS keep a bar of tabs and a navigation bar above the page.
- **Reader mode.** Shows only a page's article, in one plain style with light and dark colors, laid over the page, which stays loaded underneath. It is remembered for each address, and zooming an article sets one size for all of them. The article is made on the device from the page's HTML once that has loaded, in the tab's own engine. When a page has no article, the tab says so for a few seconds and Reader mode turns itself off.
- **The Swift engine.** Loads pages through the project's own pipeline, scrolls (with keyboard scrolling), loads linked and imported stylesheets, follows links, keeps back and forward history with scroll positions, keeps each tab where it was scrolled when switching tabs, and jumps to `#fragment` targets without refetching. Sends and stores cookies, kept by the app in a SQLite file; session cookies end at launch unless the last session is restored.
- **Text selection in the Swift engine.** Click and drag, double-click for a word, triple-click for a paragraph, Shift-click to extend, Select All, and Copy as plain text with line breaks between blocks (macOS). The selection is a DOM selection; the highlight is the accent color, painted behind the text.
- **iOS and iPadOS.** The app builds and launches in the simulators.
- **App icon.** A white globe on a pink, purple, and blue gradient, an Icon Composer file for macOS and iOS/iPadOS.

## What does not work yet

- In the Swift engine: JavaScript after a page is parsed (see [HTML](html.md)), images beyond a plain `<img>` (see [layout and paint](layout-and-paint.md)), fonts, forms, and anything in [layout](layout-and-paint.md) or [CSS](css.md) that is not built yet. Resizing lays the page out again for every new width, keeping the old layout on screen until the new one is ready: about 0.13 s for a 137 KB page in a release build, and several times that in a debug build.
- Interaction on iOS has not been tested: the simulator tools cannot tap or type.
- In a Swift engine tab, Reader mode's articles stay light in dark mode (#657) and play no video or audio (#436).
- Downloads, private windows, find in page, and sync.
- A change made less than a second before quitting is not saved; SwiftUI has no reliable hook at quit.
- The bundle identifier and signing are placeholders.
- WebKit and the Swift engine keep separate cookies.

## Decisions worth knowing

- **Built for iOS as if Apple allows third-party engines.** The project assumes Apple will allow, or be required to allow, non-WebKit rendering and JavaScript engines on iOS. Meanwhile the app can ship on WebKit and JavaScriptCore, because the renderer and the JavaScript engine are each swappable on their own, not just the whole engine per tab.
- **SwiftUI only**, no AppKit or UIKit. This cost some workarounds: the navigation controls float over the page rather than sitting in the window toolbar, because a text field in the macOS window toolbar never takes keyboard focus. One exception, approved by the owner: on macOS the app turns off the system's own window tabbing (its tab bar and menu items) with AppKit at launch, because SwiftUI has no way to (#1511).
- **WebKit through its SwiftUI API** (`WebPage`, `WebView`), not `WKWebView`.
- **History on SQLite** with a full-text index; suggestions take about a millisecond for specific text with 300,000 visits. SwiftData was rejected because its models cannot be shared across threads and it has no full-text index.
- **Drawing in bands.** The Swift engine draws the page as 1024-pixel bands, off the main actor, cached.

## Read more

- `Apps/Browser/AGENT.md`, `Packages/EngineInterface/AGENT.md`, `Packages/BrowserUI/AGENT.md`, `Packages/BrowserData/AGENT.md`, `Packages/WebKitEngine/AGENT.md`, `Packages/SwiftEngine/AGENT.md`
- Issues 17, 115, 163, 222, 249, 288, 289, 290, 353
