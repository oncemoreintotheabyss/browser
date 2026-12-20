// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Raster",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Raster",
      targets: ["Raster"]
    )
  ],
  dependencies: [
    .package(path: "../DisplayList"),
    .package(path: "../Typesetting"),
  ],
  targets: [
    .target(
      name: "Raster",
      dependencies: ["DisplayList", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "RasterTests",
      dependencies: ["DisplayList", "Raster", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
