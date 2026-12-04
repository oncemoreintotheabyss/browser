// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "HTTPCache",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "HTTPCache",
      targets: ["HTTPCache"]
    )
  ],
  targets: [
    .target(
      name: "HTTPCache",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "HTTPCacheTests",
      dependencies: ["HTTPCache"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
