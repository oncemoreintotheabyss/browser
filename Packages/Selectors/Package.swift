// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Selectors",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Selectors",
      targets: ["Selectors"]
    )
  ],
  dependencies: [
    .package(path: "../CSSParser"),
    .package(path: "../Infra"),
    // For the tests only: the library reaches a tree through `SelectorTree`
    // and must not depend on the DOM package.
    .package(path: "../DOM"),
    // Conformance tests only: parses the web-platform-tests pages that are run.
    .package(path: "../DocumentParser"),
    // Conformance tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
    // Conformance tests only: runs the testharness.js pages, in JavaScriptCore, and the ratchets.
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../WPTTestharness"),
    .package(path: "../ConformanceRunner"),
  ],
  targets: [
    .target(
      name: "Selectors",
      dependencies: ["CSSParser", "Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // What the unit tests and the conformance ratchets share: the `SelectorTree` conformer for
    // the real `DOMTree`. Not a product: the library must not depend on `DOM`.
    .target(
      name: "SelectorsTestSupport",
      dependencies: ["DOM", "Infra", "Selectors"],
      path: "Tests/SelectorsTestSupport",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter SelectorsTests` is the fast loop.
    .testTarget(
      name: "SelectorsTests",
      dependencies: ["DOM", "Infra", "Selectors", "SelectorsTestSupport"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "SelectorsConformanceTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentParser", "Infra", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "Selectors", "SelectorsTestSupport", "WPTSubtests",
        "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
