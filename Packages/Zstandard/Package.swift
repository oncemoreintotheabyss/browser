// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Zstandard",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Zstandard",
      targets: ["Zstandard"]
    )
  ],
  dependencies: [
    // The reference implementation's C library, decided in issue 1349. Only this package
    // imports it.
    .package(url: "https://github.com/meta/zstd", exact: "1.6.0")
  ],
  targets: [
    .target(
      name: "Zstandard",
      dependencies: [
        .product(name: "libzstd", package: "zstd")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "ZstandardTests",
      dependencies: ["Zstandard"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
