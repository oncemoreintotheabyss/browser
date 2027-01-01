// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebURL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebURL",
      targets: ["WebURL"]
    ),
    // What a page's URL class parses with, for whoever connects a script engine to a page.
    .library(
      name: "DocumentURLs",
      targets: ["DocumentURLs"]
    ),
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../FormEncoding"),
    .package(path: "../Infra"),
    // DocumentURLs and the tests: the seam a page's URLs go through.
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTSubtests"),
    // Tests only: runs the files that test the URL class itself in JavaScriptCore, with this
    // package's parser behind it.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "WebURL",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "DocumentURLs",
      dependencies: ["ScriptEngineInterface", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebURLTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DocumentURLs", "DOM", "FormEncoding",
        "JavaScriptCoreEngine",
        "ScriptEngineInterface", "TextEncoding", "WebURL", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
