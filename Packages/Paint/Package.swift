// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Paint",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Paint",
      targets: ["Paint"]
    )
  ],
  dependencies: [
    .package(path: "../DisplayList"),
    .package(path: "../Layout"),
    .package(path: "../StyleOutput"),
    .package(path: "../Typesetting"),
  ],
  targets: [
    .target(
      name: "Paint",
      dependencies: ["DisplayList", "Layout", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "PaintTests",
      dependencies: ["DisplayList", "Layout", "Paint", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
