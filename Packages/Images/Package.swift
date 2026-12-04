// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Images",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Images",
      targets: ["Images"]
    )
  ],
  targets: [
    .target(
      name: "Images",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ImagesTests",
      dependencies: ["Images"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
