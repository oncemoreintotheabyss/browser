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
    // Conformance tests only: the conformance ratchet.
    .package(path: "../ConformanceRunner"),
    .package(path: "../DisplayList"),
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    // Conformance tests only: the natural sizes of a check-layout page's images.
    .package(path: "../Images"),
    // Conformance tests only: reads a check-layout page's scripts to see whether they change the page.
    .package(path: "../JSLexer"),
    .package(path: "../Style"),
    .package(path: "../StyleOutput"),
    .package(path: "../Typesetting"),
    // Conformance tests only: counts the subtests of the files not run yet.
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
    // Unit tests: `swift test --filter LayoutTests` is the fast loop.
    .testTarget(
      name: "LayoutTests",
      dependencies: ["DisplayList", "Layout", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    // The conformance ratchets, and what only they depend on.
    .testTarget(
      name: "LayoutConformanceTests",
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
