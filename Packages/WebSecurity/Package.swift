// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "WebSecurity",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "WebSecurity",
      targets: ["WebSecurity"]
    )
  ],
  dependencies: [
    .package(path: "../WebURL"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "WebSecurity",
      dependencies: ["WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "WebSecurityTests",
      dependencies: ["WebSecurity", "WebURL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
