# Browser app

Read the repo's root `AGENT.md` first.
This file adds what is specific to this app.

## Scope

The app is a thin shell: it lists the engines (`EngineRegistry`), picks the store, makes one `BrowserModel` from them, and shows a `BrowserWindow` from the `BrowserUI` package in each window, with `BrowserCommands` in the menu bar and `BrowserSettingsView` in the `Settings` scene on macOS.
All views, view models, and logic live in packages under `Packages/`; if a change here is more than wiring, it belongs in a package.
This is the only place that imports an engine package (`WebKitEngine`) next to `BrowserUI`.

## Layout

- `Browser.xcodeproj`: one multiplatform SwiftUI app target, `Browser`, for macOS 27 and iOS/iPadOS 27.
- `Browser/`: the target's sources, a folder-synchronized group.
  Add a file to the folder and it is in the target; do not edit `project.pbxproj` to add files.
- `script/build`: builds the macOS app into `DerivedData/` (ignored by git).
- `script/run`: builds, then launches the macOS app.
- Both take `--release` for an optimized build, which is the one to judge speed with; without it they build Debug.

The project depends on `../../Packages/BrowserUI`, `../../Packages/WebKitEngine`, `../../Packages/SwiftEngine`, `../../Packages/BrowserData`, `../../Packages/Cookies`, `../../Packages/WebSecurity`, `../../Packages/Fetch`, `../../Packages/HTTPCache`, and `../../Packages/ProxyCredentials` as local packages.

The app keeps its data (history, bookmarks, the session, settings) in one SQLite file, `Browser/BrowserData.sqlite` in its Application Support folder; the sandbox puts that inside the app's container (on macOS, `~/Library/Containers/io.github.oncemoreintotheabyss.Browser/Data/Library/Application Support/`).
For a manual check, launch with `-DataStoreName Scratch` to use `Browser/Scratch.sqlite` instead and leave the real store alone.
Cookies for the Swift engine are in a second file beside it, `Browser/<name>.cookies.sqlite` (`BrowserData.cookies.sqlite`, or `Scratch.cookies.sqlite` with `-DataStoreName Scratch`).
To add another local package, add an `XCLocalSwiftPackageReference`, an `XCSwiftPackageProductDependency`, and a `PBXBuildFile` in the Frameworks phase, or use Xcode's Add Package Dependencies.

## Checks

CI does not build this project yet.
Before committing a change here, run:

```sh
script/build
xcodebuild -project Browser.xcodeproj -scheme Browser -destination 'generic/platform=iOS Simulator' -derivedDataPath DerivedData -quiet build
```

To look at the app in a simulator without opening Simulator: `xcrun simctl boot <device>`, build with `-destination 'platform=iOS Simulator,id=<device>'`, `xcrun simctl install <device> DerivedData/Build/Products/Debug-iphonesimulator/Browser.app`, `xcrun simctl launch <device> io.github.oncemoreintotheabyss.Browser -HomeURL <url>`, `xcrun simctl io <device> screenshot <file>`, then `xcrun simctl shutdown <device>`.
`simctl` cannot tap or type, so this shows layout and loading, not interaction.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
