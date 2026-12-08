// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JavaScriptCoreEngine",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JavaScriptCoreEngine",
      targets: ["JavaScriptCoreEngine"]
    )
  ],
  dependencies: [
    .package(path: "../ScriptEngineInterface")
  ],
  targets: [
    .target(
      name: "JavaScriptCoreEngine",
      dependencies: ["ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JavaScriptCoreEngineTests",
      dependencies: ["JavaScriptCoreEngine", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
