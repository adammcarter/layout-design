// swift-tools-version: 6.2

import PackageDescription

let strictSettings: [SwiftSetting] = [
  .unsafeFlags(["-warnings-as-errors"]),
]

let package = Package(
  name: "AppModules",
  platforms: [
    .macOS("27.0"),
  ],
  products: [
    .library(
      name: "CanvasView",
      targets: ["CanvasView"],
    ),
    .library(
      name: "AppUI",
      targets: ["AppUI"],
    ),
  ],
  dependencies: [
    .package(path: "../../Shared"),
  ],
  targets: [
    .target(
      name: "CanvasView",
      dependencies: [
        .product(name: "CanvasRender", package: "Shared"),
        .product(name: "CoreBehaviour", package: "Shared"),
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CoreGeometry", package: "Shared"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CanvasViewTests",
      dependencies: [
        "CanvasView",
        .product(name: "CanvasRender", package: "Shared"),
        .product(name: "CoreBehaviour", package: "Shared"),
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CoreGeometry", package: "Shared"),
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "AppUI",
      dependencies: [
        "CanvasView",
        .product(name: "AgentPresence", package: "Shared"),
        .product(name: "CanvasRender", package: "Shared"),
        .product(name: "DiagramFiles", package: "Shared"),
        .product(name: "CoreBehaviour", package: "Shared"),
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CorePresets", package: "Shared"),
        .product(name: "MermaidRender", package: "Shared"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "AppUITests",
      dependencies: [
        "AppUI",
        "CanvasView",
        .product(name: "AgentPresence", package: "Shared"),
        .product(name: "CanvasRender", package: "Shared"),
        .product(name: "DiagramFiles", package: "Shared"),
        .product(name: "CoreBehaviour", package: "Shared"),
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CoreGeometry", package: "Shared"),
        .product(name: "CorePresets", package: "Shared"),
        .product(name: "MermaidRender", package: "Shared"),
      ],
      swiftSettings: strictSettings,
    ),
  ],
)
