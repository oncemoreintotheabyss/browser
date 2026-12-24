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
    .package(path: "../Infra"),
    // Number::toString, for the numbers in a serialized CSP report.
    .package(path: "../JSNumerics"),
    .package(path: "../WebURL"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: read the generated security-features pages' markup and script.
    .package(path: "../HTMLParser"),
    .package(path: "../JSParser"),
    // Tests only: Fetch's "get, decode, and split" for the X-Frame-Options values.
    .package(path: "../MIMESniffing"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "WebSecurity",
      dependencies: ["Infra", "JSNumerics", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter WebSecurityTests` is the fast loop.
    .testTarget(
      name: "WebSecurityTests",
      dependencies: ["WebSecurity", "WebURL"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "WebSecurityConformanceTests",
      dependencies: [
        "ConformanceRunner", "HTMLParser", "JSParser", "MIMESniffing", "WebSecurity", "WebURL",
        "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
