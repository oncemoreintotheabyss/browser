// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "URLPattern",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "URLPattern",
      targets: ["URLPattern"]
    )
  ],
  dependencies: [
    .package(path: "../Infra"),
    .package(path: "../JSRegExp"),
    .package(path: "../WebURL"),
    // Tests only: the ratchet, and the subtests of the files not run yet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WPTSubtests"),
    // Tests only: runs the files whose cases are in the script in JavaScriptCore, with this
    // package's patterns behind its URLPattern class.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    // Tests only: a page's fetch() to wptserve, for the files that fetch their data, and the
    // decoders its response.json() asks for.
    .package(path: "../Fetch"),
    .package(path: "../FormEncoding"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "URLPattern",
      dependencies: ["Infra", "JSRegExp", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "URLPatternTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DOM", "FormEncoding", "JavaScriptCoreEngine",
        .product(name: "PageFetching", package: "Fetch"), "ScriptEngineInterface",
        "TextEncoding", "URLPattern", "WebURL",
        .product(name: "WPTPageFetching", package: "Fetch"), "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
