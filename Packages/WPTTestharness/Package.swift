// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WPTTestharness",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WPTTestharness",
      targets: ["WPTTestharness"]
    )
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../PageScripts"),
    .package(path: "../ScriptEngineInterface"),
    // For the tests only: the adapter reaches an engine through ScriptEngineInterface.
    .package(path: "../JavaScriptCoreEngine"),
  ],
  targets: [
    .target(
      name: "WPTTestharness",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentParser", "PageScripts", "ScriptEngineInterface",
      ],
      resources: [
        .copy("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WPTTestharnessTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentParser", "JavaScriptCoreEngine",
        "ScriptEngineInterface", "WPTTestharness",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
