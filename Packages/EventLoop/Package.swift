// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "EventLoop",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "EventLoop",
      targets: ["EventLoop"]
    )
  ],
  targets: [
    .target(
      name: "EventLoop",
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "EventLoopTests",
      dependencies: ["EventLoop"],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
