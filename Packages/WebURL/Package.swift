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
    )
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../FormEncoding"),
    .package(path: "../Infra"),
    .package(path: "../TextEncoding"),
    .package(path: "../WPTSubtests"),
    // Tests only: runs the files that test the URL class itself in JavaScriptCore, with this
    // package's parser behind it.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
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
    .testTarget(
      name: "WebURLTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DOM", "FormEncoding", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "TextEncoding", "WebURL", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
