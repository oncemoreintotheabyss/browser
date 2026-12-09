# Browser app

Read the repo's root `AGENT.md` first. This file adds what is specific to this app.

## Scope

The app is a thin shell: it lists the engines (`EngineRegistry`), picks the store, makes one `BrowserModel` from them, and shows a `BrowserWindow` from the `BrowserUI` package in each window, with `BrowserCommands` in the menu bar and `BrowserSettingsView` in the `Settings` scene on macOS.
All views, view models, and logic live in packages under `Packages/`; if a change here is more than wiring, it belongs in a package.
This is the only place that imports an engine package (`WebKitEngine`) next to `BrowserUI`.

## Layout

- `Browser.xcodeproj`: one multiplatform SwiftUI app target, `Browser`, for macOS 27 and iOS/iPadOS 27.
- `Browser/`: the target's sources, a folder-synchronized group. Add a file to the folder and it is in the target; do not edit `project.pbxproj` to add files.
- `script/build`: builds the macOS app into `DerivedData/` (ignored by git).
- `script/run`: builds, then launches the macOS app.

The project depends on `../../Packages/BrowserUI`, `../../Packages/WebKitEngine`, `../../Packages/SwiftEngine`, `../../Packages/BrowserData`, and `../../Packages/Cookies` as local packages.

The app keeps its data (history, bookmarks, the session, settings) in one SQLite file, `Browser/BrowserData.sqlite` in its Application Support folder; the sandbox puts that inside the app's container (on macOS, `~/Library/Containers/io.github.oncemoreintotheabyss.Browser/Data/Library/Application Support/`). For a manual check, launch with `-DataStoreName Scratch` to use `Browser/Scratch.sqlite` instead and leave the real store alone.
Cookies for the Swift engine are in a second file beside it, `Browser/<name>.cookies.sqlite` (`BrowserData.cookies.sqlite`, or `Scratch.cookies.sqlite` with `-DataStoreName Scratch`).
To add another local package, add an `XCLocalSwiftPackageReference`, an `XCSwiftPackageProductDependency`, and a `PBXBuildFile` in the Frameworks phase, or use Xcode's Add Package Dependencies.

## Checks

CI does not build this project yet. Before committing a change here, run:

```sh
script/build
xcodebuild -project Browser.xcodeproj -scheme Browser -destination 'generic/platform=iOS Simulator' -derivedDataPath DerivedData -quiet build
```

To look at the app in a simulator without opening Simulator: `xcrun simctl boot <device>`, build with `-destination 'platform=iOS Simulator,id=<device>'`, `xcrun simctl install <device> DerivedData/Build/Products/Debug-iphonesimulator/Browser.app`, `xcrun simctl launch <device> io.github.oncemoreintotheabyss.Browser -HomeURL <url>`, `xcrun simctl io <device> screenshot <file>`, then `xcrun simctl shutdown <device>`.
`simctl` cannot tap or type, so this shows layout and loading, not interaction.

## Decisions

Newest first.

- Downloads (issue 366): the app adds `BrowserUI`'s `DownloadsWindow` scene on macOS, and the sandbox may read and write the user's Downloads folder (`ENABLE_FILE_ACCESS_DOWNLOADS_FOLDER = readwrite`, which signs in `com.apple.security.files.downloads.read-write`), where pages save downloads. Rejected: asking where to save each download (a save panel is AppKit, and browsers default to Downloads).
- The browser windows are `WindowGroup(id: BrowserWindow.sceneID, for: UUID.self)`, each presenting its own identity through `BrowserWindow(model:windowID:)`, so a page opened from the Bookmarks or History window brings its browser window forward (issue 355; see `Packages/BrowserUI/AGENT.md`). SwiftUI's restoration of the group stays off on macOS, so the values are never restored; the app's own session restore is unchanged.
- The engines get the cookie store wrapped in `SessionStartingCookieStore`, which makes every call wait for the launch's decision to end the last session or keep it (`CookieSessionStart.run()` returns it), so no fetch can send a session cookie that is about to be ended (issue 356). The wait is one settings read at launch and nothing after. Rejected: reading the settings synchronously before making the engines (the store is async, and blocking the main thread at launch on a database read is worse), and a launch policy inside the `Cookies` package (when a session ends is the app's decision, as that package's contract says).
- The app icon is `Browser/AppIcon.icon`, an Icon Composer file (a folder with `icon.json` and SVG layers in `Assets/`), the format the 27 SDKs build for both macOS and iOS/iPadOS from one design (`"squares" : "shared"`); `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` names it, and the folder-synchronized group puts it in the target. Checked: the build makes `AppIcon.icns` and `Assets.car`, and the rendered icon shows the globe on the gradient. Design: an original, slightly tilted wireframe globe in white (a glass layer) on a pink, purple, and blue linear gradient (an SVG layer, because the gradient has three stops). Not the SF Symbol `globe.desk` the issue (290) asked for: Apple's Human Interface Guidelines prohibit using SF Symbols, or images confusingly similar to them, in app icons, logos, or other trademark use ([SF Symbols](https://developer.apple.com/design/human-interface-guidelines/sf-symbols)). The owner chose the original globe. Rejected: an asset catalog `AppIcon.appiconset` (the older form, no layers or Liquid Glass), and tracing any SF Symbol. Edit it with Icon Composer (in Xcode's Applications folder). The name stays `Browser`.
- Cookies are on for the Swift engine. The app owns one `SQLiteCookieStore` (`CookieStoreLocation`, falling back to an `InMemoryCookieStore` with a logged error when the file cannot be opened) and hands it to `SwiftEngine(cookieStore:)`. At launch `CookieSessionStart` calls `endSession()` unless the last session is restored (the `restoresLastSession` setting is on and no `-HomeURL` was given), so restored tabs keep their session cookies. A separate file rather than tables in `BrowserData.sqlite`: the `Cookies` package owns its schema, and a private window or a profile can swap the whole store. (The gap where a page loading in the first instant could send a session cookie from before is closed, see above.) WebKit keeps its own cookies; the two engines do not share a jar. The project lists `Cookies` as a direct package dependency, because the app names its types.
- HSTS is on for the Swift engine the same way: the app owns one `SQLiteHSTSStore` (`HSTSStoreLocation`, `Browser/<name>.hsts.sqlite`, falling back to an `InMemoryHSTSStore` with a logged error) and hands it to `SwiftEngine(cookieStore:hstsStore:)`, so a site that sent `Strict-Transport-Security` over `https` is loaded over `https` afterwards. No preload list yet (#336). The project lists `WebSecurity` as a direct package dependency for the same reason as `Cookies`.
- The Swift engine has a disk HTTP cache: `HTTPCacheLocation` makes one `PrivateCache` over a `DiskCacheStore` in `Browser/<name>.http-cache` under the app's Caches folder (which the system may empty), made once at launch and handed to `SwiftEngine(cookieStore:hstsStore:httpCache:)`, so it lasts as long as the engine. Every top-level site shares it (#498). The project lists `Fetch` and `HTTPCache` as direct package dependencies, because the app names `HTTPCachePartition`, `PrivateCache`, and `DiskCacheStore`.
- On macOS the app adds `BrowserUI`'s `BookmarksWindow` and `HistoryWindow` scenes, so bookmarks and history are windows of their own there (issue 289).
- On macOS the app adds `BrowserUI`'s `AboutWindow` scene, which About Browser opens instead of the system's About panel, so Command-W closes the About window when it is in front (issue 288).
- `SwiftEngine` is registered after `WebKitEngine`, so WebKit stays the default for a new tab and the engine picker offers "Swift". Checked in the running macOS app: switching a tab to Swift reloads its address with the Swift engine, links and back and forward work. Plain `http` sites other than localhost fail under App Transport Security with the Swift engine (URLSession enforces it, WebKit's web content does not); allowing them needs an Info.plist with `NSAppTransportSecurity`, which the generated Info.plist cannot hold. Left for a decision of its own.
- The store is `BrowserData`'s `SQLiteBrowserDataStore` at `Application Support/Browser/<name>.sqlite`, where the name is `BrowserData` unless the `-DataStoreName` launch argument gives another (letters, digits, and hyphens only, so it cannot leave the folder). A store that cannot be opened (for example, one written by a newer build) is left untouched, the failure is logged, and the app runs on an in-memory store rather than not starting. The project lists `BrowserData` as a direct package dependency, because the app now names its types; before, it only arrived through `BrowserUI`.
- Checked in the running macOS app with a scratch store: two windows with three tabs were saved on quit and came back as two windows with the same tabs and selection; restored tabs did not add visits; turning off restore, setting a home page, and choosing Bing in Settings were saved and took effect after a relaunch.
- On macOS the browser windows' `WindowGroup` has `restorationBehavior(.disabled)`: `BrowserUI` restores the last session from the store, and the system reopening windows as well would make extra windows. (`.disabled` is not available on iOS, hence the `#if`.) The group has the identifier `BrowserWindow.sceneID` so a window can open the others a restored session needs.
- The settings are `BrowserUI`'s `BrowserSettingsView` in a `Settings` scene on macOS, which gives the Settings menu item and Command-Comma. The home page, the search provider, and restoring the session are settings now, kept in the store; this replaces the previous decision below that named the search provider in the app.
- `-HomeURL <url>` (the `HomeURL` user default, read by `LaunchArguments`) still works for scripted checks: it is a home page that wins over the setting, and it stops the last session from being restored, so a check starts where it asks to. It is no longer the user-facing setting.
- (Superseded: the search provider is a setting now.) The search provider is named in the app (`SearchProvider.duckDuckGo` in `BrowserApp`) and passed to each window, so it is the app's to turn into a setting later.
- The engines are a list in `EngineRegistry`, an app-side value, and every window gets the whole list. The first entry is the default for a new tab. Adding an engine is adding its package to the project and one line to the list; `BrowserUI` shows the per-tab engine choice by itself once the list has two entries. `EngineRegistry` imports `EngineInterface` for `any Engine`; the project does not list that package itself, it arrives through `BrowserUI` and `WebKitEngine`.
- Windows are a plain `WindowGroup`, which gives New Window (Command-N) on macOS and iPadOS. Tabs are `BrowserUI`'s, inside each window.
- (Superseded: the home page is a setting, and `-HomeURL` overrides it, see above.) The home page is the `HomeURL` user default when set, else `https://example.com/`. There is no settings UI (plan milestone A-7); the default exists so the app can be launched at a chosen page (`open Browser.app --args -HomeURL <url>`), which is how a change is checked in the running app without typing into it. Rejected: a custom launch argument parser; the arguments domain of `UserDefaults` already does this.
- The app is sandboxed with only the outgoing network entitlement, and uses the hardened runtime, set through build settings (`ENABLE_APP_SANDBOX`, `ENABLE_OUTGOING_NETWORK_CONNECTIONS`, `ENABLE_HARDENED_RUNTIME`) so there is no entitlements file. A browser should start from the least privilege that works.
- The bundle identifier is `io.github.oncemoreintotheabyss.Browser`, derived from the repo's GitHub organization. It is a placeholder for the owner to replace; no signing team is set, so macOS builds are signed to run locally.
- (Superseded: the app has an icon, `AppIcon.icon`, see above.) No asset catalog and no app icon yet; the Info.plist is generated from build settings. Fewer files to keep valid by hand.
- A shared scheme, `Browser`, is checked in so `xcodebuild -scheme Browser` works on a fresh clone without opening Xcode.
- The project file was written by hand (there is no command-line generator for Xcode projects) in the Xcode 16+ format, object version 77, which folder-synchronized groups need. Object identifiers are hand-assigned, starting with `B0`. Rejected: a SwiftPM executable package, which cannot produce an iOS app or a proper app bundle.
- `script/build` writes to `DerivedData/` inside this folder, so `script/run` knows where the app is and nothing depends on Xcode's global derived data.
