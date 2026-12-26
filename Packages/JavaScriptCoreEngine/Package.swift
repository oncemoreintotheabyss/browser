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
    .package(path: "../HTMLParser"),
    .package(path: "../Infra"),
    .package(path: "../ScriptEngineInterface"),
    // Tests only: the page's form encodings, image decoder, MIME type parser, text encodings,
    // URL parser, and URL patterns, behind the host's seams.
    .package(path: "../FormEncoding"),
    .package(path: "../Images"),
    .package(path: "../MIMESniffing"),
    .package(path: "../TextEncoding"),
    .package(path: "../URLPattern"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "JavaScriptCoreEngine",
      dependencies: ["DOM", "DocumentParser", "HTMLParser", "Infra", "ScriptEngineInterface"],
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
        "DOM", "DocumentParser", "FormEncoding", "HTMLParser", "Images", "Infra",
        "JavaScriptCoreEngine",
        "MIMESniffing", "ScriptEngineInterface", "TextEncoding", "URLPattern", "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
