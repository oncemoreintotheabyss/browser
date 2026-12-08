// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "ScriptEngineInterface",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "ScriptEngineInterface",
      targets: ["ScriptEngineInterface"]
    )
  ],
  targets: [
    .target(
      name: "ScriptEngineInterface",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ScriptEngineInterfaceTests",
      dependencies: ["ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
