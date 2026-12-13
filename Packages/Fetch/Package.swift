// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Fetch",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Fetch",
      targets: ["Fetch"]
    )
  ],
  dependencies: [
    .package(path: "../Cookies"),
    .package(path: "../HPACK"),
    .package(path: "../MIMESniffing"),
    .package(path: "../QPACK"),
    .package(path: "../WebSecurity"),
    .package(path: "../WebURL"),
    // Tests only: what opaque-response blocking asks of a script.
    .package(path: "../JSParser"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "Fetch",
      dependencies: ["Cookies", "HPACK", "MIMESniffing", "QPACK", "WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "FetchTests",
      dependencies: [
        "Cookies", "Fetch", "HPACK", "JSParser", "MIMESniffing", "WebSecurity", "WebURL",
        "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
