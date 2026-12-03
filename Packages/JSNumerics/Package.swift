// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JSNumerics",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JSNumerics",
      targets: ["JSNumerics"]
    )
  ],
  targets: [
    .target(
      name: "JSNumerics",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JSNumericsTests",
      dependencies: ["JSNumerics"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
