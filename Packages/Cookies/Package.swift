// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Cookies",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Cookies",
      targets: ["Cookies"]
    )
  ],
  dependencies: [
    .package(path: "../WebURL")
  ],
  targets: [
    .target(
      name: "Cookies",
      dependencies: ["WebURL"],
      resources: [
        .process("Resources")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "CookiesTests",
      dependencies: ["Cookies", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
