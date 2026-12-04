// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "DisplayList",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "DisplayList",
      targets: ["DisplayList"]
    )
  ],
  targets: [
    .target(
      name: "DisplayList",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "DisplayListTests",
      dependencies: ["DisplayList"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
