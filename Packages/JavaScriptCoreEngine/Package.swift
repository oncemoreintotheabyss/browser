// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "JavaScriptCoreEngine",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "JavaScriptCoreEngine",
      targets: ["JavaScriptCoreEngine"]
    )
  ],
  dependencies: [
    .package(path: "../DOM"),
    .package(path: "../DocumentParser"),
    .package(path: "../ScriptEngineInterface"),
    // Tests only: the page's form encodings, MIME type parser, and text encodings, behind
    // the host's seams.
    .package(path: "../FormEncoding"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
  ],
  targets: [
    .target(
      name: "JavaScriptCoreEngine",
      dependencies: ["DOM", "DocumentParser", "ScriptEngineInterface"],
      resources: [
        .copy("Bindings")
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "JavaScriptCoreEngineTests",
      dependencies: [
        "DOM", "DocumentParser", "FormEncoding", "JavaScriptCoreEngine", "MIMESniffing",
        "ScriptEngineInterface", "TextEncoding",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
