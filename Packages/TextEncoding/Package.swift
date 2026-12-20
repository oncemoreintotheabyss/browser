// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "TextEncoding",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "TextEncoding",
      targets: ["TextEncoding"]
    )
  ],
  dependencies: [
    .package(path: "../Infra"),
    // Tests only: the conformance ratchet, and the subtests of the files not run yet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WPTSubtests"),
    // Tests only: runs the files that need only TextDecoder and TextEncoder in
    // JavaScriptCore, with this package's encodings behind those classes.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../WPTTestharness"),
  ],
  targets: [
    .target(
      name: "TextEncoding",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TextEncodingTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DOM", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "TextEncoding", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
