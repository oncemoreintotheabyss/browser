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
    .package(path: "../DisplayList"),
    .package(path: "../Layout"),
    .package(path: "../Paint"),
    .package(path: "../Raster"),
    .package(path: "../StyleOutput"),
    .package(path: "../Typesetting"),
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
      dependencies: ["DisplayList", "Layout", "Paint", "Raster", "StyleOutput", "Typesetting"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "RenderPageTests",
      dependencies: ["DisplayList", "Raster", "RenderPage"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
