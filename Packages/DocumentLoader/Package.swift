// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "DocumentLoader",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "DocumentLoader",
      targets: ["DocumentLoader"]
    )
  ],
  dependencies: [
    // Conformance tests only: the ratchets.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../Fetch"),
    .package(path: "../HTMLParser"),
    .package(path: "../Infra"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../WebURL"),
    // XMLDecoding: finds an XML document's encoding and decodes its bytes.
    .package(path: "../XMLSyntax"),
    // Conformance tests only: names the subtests of the files ported by hand and of the files not run yet.
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .target(
      name: "DocumentLoader",
      dependencies: [
        "DOM", "DocumentParser", "Fetch", "HTMLParser", "Infra", "MIMESniffing", "TextEncoding",
        "WebURL",
        .product(name: "XMLDecoding", package: "XMLSyntax"),
        .product(name: "XMLSyntax", package: "XMLSyntax"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // What the unit tests and the conformance ratchets share: the fixture network and the
    // readers of headers files and html5lib's encoding format. Not a product.
    .target(
      name: "DocumentLoaderTestSupport",
      dependencies: ["DocumentLoader", "Fetch", "WebURL"],
      path: "Tests/DocumentLoaderTestSupport",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // Unit tests: `swift test --filter DocumentLoaderTests` is the fast loop.
    .testTarget(
      name: "DocumentLoaderTests",
      dependencies: [
        "DOM", "DocumentLoader", "DocumentLoaderTestSupport", "DocumentParser", "Fetch",
        "TextEncoding", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "DocumentLoaderConformanceTests",
      dependencies: [
        "ConformanceRunner", "DOM", "DocumentLoader", "DocumentLoaderTestSupport",
        "DocumentParser", "TextEncoding", "WebURL", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
