// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Layout",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Layout",
      targets: ["Layout"]
    )
  ],
  dependencies: [
    .package(path: "../DisplayList"),
    .package(path: "../StyleOutput"),
  ],
  targets: [
    .target(
      name: "Layout",
      dependencies: ["DisplayList", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "LayoutTests",
      dependencies: ["DisplayList", "Layout", "StyleOutput"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
