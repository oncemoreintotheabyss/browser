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
  dependencies: [
    .package(path: "../DisplayList")
  ],
  targets: [
    .target(
      name: "Images",
      dependencies: ["DisplayList"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ImagesTests",
      dependencies: ["DisplayList", "Images"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
