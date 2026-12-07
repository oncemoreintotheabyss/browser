// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "Layout",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "Layout",
      targets: ["Layout"]
    )
  ],
  dependencies: [
    .package(path: "../DisplayList"),
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../Style"),
    .package(path: "../StyleOutput"),
    .package(path: "../Typesetting"),
  ],
  targets: [
    .target(
      name: "Layout",
      dependencies: ["DisplayList", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "LayoutTests",
      // DocumentParser, DOM, and Style only run web-platform-tests pages
      // through the pipeline; the library depends on none of them.
      dependencies: [
        "DisplayList", "DocumentParser", "DOM", "Layout", "Style", "StyleOutput", "Typesetting",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
