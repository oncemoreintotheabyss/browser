// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebIDL",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebIDL",
      targets: ["WebIDL"]
    )
  ],
  dependencies: [
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: counts the subtests of web-platform-tests' webidl files.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "WebIDL",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebIDLTests",
      dependencies: ["ConformanceRunner", "WebIDL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
