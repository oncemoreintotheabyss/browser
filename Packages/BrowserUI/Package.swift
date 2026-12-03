// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "BrowserUI",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "BrowserUI",
      targets: ["BrowserUI"]
    )
  ],
  dependencies: [
    .package(path: "../EngineInterface")
  ],
  targets: [
    .target(
      name: "BrowserUI",
      dependencies: ["EngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "BrowserUITests",
      dependencies: ["BrowserUI", "EngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
