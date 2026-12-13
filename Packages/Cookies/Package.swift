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
    .package(path: "../WebURL"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: counts the subtests of web-platform-tests' cookie files.
    .package(path: "../WPTSubtests"),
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
      dependencies: ["ConformanceRunner", "Cookies", "WebURL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
