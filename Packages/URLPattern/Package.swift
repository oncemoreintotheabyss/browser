// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "URLPattern",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "URLPattern",
      targets: ["URLPattern"]
    )
  ],
  dependencies: [
    .package(path: "../Infra"),
    .package(path: "../JSRegExp"),
    .package(path: "../WebURL"),
    // Tests only: the ratchet, and the subtests of the files not run yet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "URLPattern",
      dependencies: ["Infra", "JSRegExp", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "URLPatternTests",
      dependencies: ["ConformanceRunner", "URLPattern", "WebURL", "WPTSubtests"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
