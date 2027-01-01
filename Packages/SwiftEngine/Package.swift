// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "SwiftEngine",
  platforms: [
    .iOS(.v27),
    .macOS(.v27),
  ],
  products: [
    .library(
      name: "SwiftEngine",
      targets: ["SwiftEngine"]
    )
  ],
  dependencies: [
    .package(path: "../Cookies"),
    .package(path: "../CSSParser"),
    .package(path: "../DisplayList"),
    .package(path: "../DocumentLoader"),
    .package(path: "../DocumentParser"),
    .package(path: "../DOM"),
    .package(path: "../EngineInterface"),
    .package(path: "../EventLoop"),
    .package(path: "../Fetch"),
    .package(path: "../FormEncoding"),
    .package(path: "../Images"),
    .package(path: "../Infra"),
    .package(path: "../JavaScriptCoreEngine"),
    .package(path: "../JSParser"),
    .package(path: "../Layout"),
    .package(path: "../MIMESniffing"),
    .package(path: "../PageScripts"),
    .package(path: "../Paint"),
    .package(path: "../Raster"),
    .package(path: "../ScriptEngineInterface"),
    .package(path: "../Style"),
    .package(path: "../StyleOutput"),
    .package(path: "../TextEncoding"),
    .package(path: "../Typesetting"),
    .package(path: "../WebSecurity"),
    .package(path: "../WebURL"),
  ],
  targets: [
    .target(
      name: "SwiftEngine",
      dependencies: [
        "Cookies", "CSSParser", "DisplayList", "DocumentLoader", "DocumentParser", "DOM",
        "EngineInterface", "EventLoop", "Fetch", "Images", "Infra", "JavaScriptCoreEngine",
        "JSParser", "Layout", "MIMESniffing", "PageScripts", "Paint", "Raster",
        "ScriptEngineInterface", "Style", "StyleOutput", "TextEncoding", "Typesetting",
        "WebSecurity", "WebURL",
        .product(name: "DocumentCookies", package: "Cookies"),
        .product(name: "DocumentEncodings", package: "TextEncoding"),
        .product(name: "DocumentForms", package: "FormEncoding"),
        .product(name: "DocumentMIMETypes", package: "MIMESniffing"),
        .product(name: "DocumentURLs", package: "WebURL"),
        .product(name: "PageFetching", package: "Fetch"),
        .product(name: "PageStyle", package: "Style"),
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
    .testTarget(
      name: "SwiftEngineTests",
      dependencies: [
        "Cookies", "DisplayList", "DocumentLoader", "DOM", "EngineInterface", "Fetch",
        "JavaScriptCoreEngine", "Layout", "Paint", "Raster",
        "Style", "StyleOutput", "SwiftEngine", "Typesetting", "WebSecurity",
        "WebURL",
      ],
      swiftSettings: [
        .enableUpcomingFeature("ApproachableConcurrency")
      ]
    ),
  ]
)
