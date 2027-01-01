// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "MIMESniffing",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "MIMESniffing",
      targets: ["MIMESniffing"]
    ),
    // What reads the MIME types of a page's bodies, for whoever connects a script
    // engine to a page.
    .library(
      name: "DocumentMIMETypes",
      targets: ["DocumentMIMETypes"]
    ),
  ],
  dependencies: [
    .package(path: "../Infra"),
    // DocumentMIMETypes and the tests: the seam a page goes through.
    .package(path: "../ScriptEngineInterface"),
    // Tests only: the conformance ratchets.
    .package(path: "../ConformanceRunner"),
    // Tests only: web-platform-tests' MIME type data names the encoding a `charset` yields.
    .package(path: "../TextEncoding"),
    // Tests only: names the subtests of the files ported by hand and of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "MIMESniffing",
      dependencies: ["Infra"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "DocumentMIMETypes",
      dependencies: ["MIMESniffing", "ScriptEngineInterface"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "MIMESniffingTests",
      dependencies: [
        "ConformanceRunner", "DocumentMIMETypes", "MIMESniffing", "ScriptEngineInterface",
        "TextEncoding", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
