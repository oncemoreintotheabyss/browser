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
    // Tests only: the conformance ratchet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DisplayList"),
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    // Tests only: the natural sizes of a check-layout page's images.
    .package(path: "../Images"),
    // Tests only: reads a check-layout page's scripts to see whether they change the page.
    .package(path: "../JSLexer"),
    .package(path: "../Style"),
    .package(path: "../StyleOutput"),
    .package(path: "../Typesetting"),
    // Tests only: counts the subtests of the files not run yet.
    .package(path: "../WPTSubtests"),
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
        "ConformanceRunner", "DisplayList", "DocumentParser", "DOM", "Images", "JSLexer",
        "Layout", "Style", "StyleOutput", "Typesetting", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
