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
    // For the tests only: parses the web-platform-tests pages that are run.
    .package(path: "../DocumentParser"),
    // For the tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
    // For the tests only: runs the testharness.js pages, in JavaScriptCore.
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
    .testTarget(
      name: "SelectorsTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentParser", "Infra", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "Selectors", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
