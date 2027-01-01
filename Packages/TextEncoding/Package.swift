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
    ),
    // What a page's TextDecoder and TextEncoder go through, for whoever connects a script
    // engine to a page.
    .library(
      name: "DocumentEncodings",
      targets: ["DocumentEncodings"]
    ),
  ],
  dependencies: [
    .package(path: "../Infra"),
    // DocumentEncodings and the tests: the seam a page goes through.
    .package(path: "../ScriptEngineInterface"),
    // Tests only: the conformance ratchet, and the subtests of the files not run yet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WPTSubtests"),
    // Tests only: runs the files that need only TextDecoder and TextEncoder in
    // JavaScriptCore, with this package's encodings behind those classes.
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../JavaScriptCoreEngine"),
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
    .target(
      name: "DocumentEncodings",
      dependencies: ["TextEncoding", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TextEncodingTests",
      dependencies: [
        "ConformanceRunner", "DocumentEncodings", "DocumentParser", "DOM", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "TextEncoding", "WPTSubtests", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
