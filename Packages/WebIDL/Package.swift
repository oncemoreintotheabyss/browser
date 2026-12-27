// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebIDL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebIDL",
      targets: ["WebIDL"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: counts the subtests of web-platform-tests' webidl files.
    .package(path: "../WPTSubtests"),
    // Tests only: runs the webidl pages whole, in JavaScriptCore, judged by upstream's
    // testharness.js.
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../WPTTestharness"),
    // Tests only: the pages' `element.style`, Style's PageStyle.
    .package(path: "../Style"),
  ],
  targets: [
    .target(
      name: "WebIDL",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebIDLTests",
      dependencies: ["ConformanceRunner", "WebIDL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The page ratchets, and what only they depend on.
    .testTarget(
      name: "WebIDLConformanceTests",
      dependencies: [
        "ConformanceRunner", "DocumentParser", "DOM", "JavaScriptCoreEngine",
        .product(name: "PageStyle", package: "Style"), "ScriptEngineInterface", "WPTSubtests",
        "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
