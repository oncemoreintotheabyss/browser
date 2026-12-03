// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebKitEngine",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebKitEngine",
      targets: ["WebKitEngine"]
    )
  ],
  dependencies: [
    .package(path: "../EngineInterface")
  ],
  targets: [
    .target(
      name: "WebKitEngine",
      dependencies: ["EngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebKitEngineTests",
      dependencies: ["EngineInterface", "WebKitEngine"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
