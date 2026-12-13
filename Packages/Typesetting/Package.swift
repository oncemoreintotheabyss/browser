// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Typesetting",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Typesetting",
      targets: ["Typesetting"]
    )
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../DisplayList"),
  ],
  targets: [
    .target(
      name: "Typesetting",
      dependencies: ["DisplayList"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "TypesettingTests",
      dependencies: ["ConformanceRunner", "DisplayList", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
