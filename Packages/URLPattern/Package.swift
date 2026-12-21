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
    .package(path: "../FormEncoding"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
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
        "ScriptEngineInterface", "URLPattern", "WebURL", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
