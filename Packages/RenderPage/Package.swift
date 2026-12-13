// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "RenderPage",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .executable(
      name: "render-page",
      targets: ["render-page"]
    ),
    .library(
      name: "RenderPage",
      targets: ["RenderPage"]
    ),
  ],
  dependencies: [
    .package(path: "../ConformanceRunner"),
    .package(path: "../CSSParser"),
    .package(path: "../DisplayList"),
    .package(path: "../DocumentLoader"),
    .package(path: "../DOM"),
    .package(path: "../Images"),
    .package(path: "../Layout"),
    .package(path: "../Paint"),
    .package(path: "../Raster"),
    .package(path: "../Style"),
    .package(path: "../StyleOutput"),
    .package(path: "../TextEncoding"),
    .package(path: "../Typesetting"),
    .package(path: "../WebURL"),
    .package(path: "../WPTSubtests"),
  ],
  targets: [
    .executableTarget(
      name: "render-page",
      dependencies: ["RenderPage"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .target(
      name: "RenderPage",
      dependencies: [
        "CSSParser", "DisplayList", "DocumentLoader", "DOM", "Images", "Layout", "Paint", "Raster",
        "Style", "StyleOutput", "TextEncoding", "Typesetting", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "RenderPageTests",
      // DocumentLoader, DOM, and WebURL read web-platform-tests pages'
      // `rel=match` links and fuzzy metadata; WPTSubtests finds the
      // reftests in a folder as Layout's not-run-yet count does.
      dependencies: [
        "ConformanceRunner", "DisplayList", "DocumentLoader", "DOM", "Raster", "RenderPage",
        "StyleOutput", "WebURL", "WPTSubtests",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
