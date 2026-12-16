// swift-tools-version: 6.2

import PackageDescription

let strictSettings: [SwiftSetting] = [
  .unsafeFlags(["-warnings-as-errors"]),
]

let package = Package(
  name: "Shared",
  platforms: [
    .macOS("27.0"),
    .iOS("27.0"),
    .visionOS("27.0"),
  ],
  products: [
    .library(
      name: "CoreGeometry",
      targets: ["CoreGeometry"],
    ),
    .library(
      name: "CoreDiagram",
      targets: ["CoreDiagram"],
    ),
    .library(
      name: "CorePresets",
      targets: ["CorePresets"],
    ),
    .library(
      name: "DiagramFiles",
      targets: ["DiagramFiles"],
    ),
    .library(
      name: "CoreLayout",
      targets: ["CoreLayout"],
    ),
    .library(
      name: "CoreBehaviour",
      targets: ["CoreBehaviour"],
    ),
    .library(
      name: "CanvasRender",
      targets: ["CanvasRender"],
    ),
    .library(
      name: "DiagramPictures",
      targets: ["DiagramPictures"],
    ),
    .library(
      name: "MermaidRender",
      targets: ["MermaidRender"],
    ),
    .library(
      name: "AgentPresence",
      targets: ["AgentPresence"],
    ),
  ],
  targets: [
    .target(
      name: "CoreGeometry",
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CoreGeometryTests",
      dependencies: ["CoreGeometry"],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "CoreDiagram",
      dependencies: ["CoreGeometry"],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CoreDiagramTests",
      dependencies: [
        "CoreDiagram",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "CorePresets",
      dependencies: ["CoreDiagram"],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CorePresetsTests",
      dependencies: [
        "CorePresets",
        "CoreDiagram",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "DiagramFiles",
      dependencies: [
        "CoreDiagram",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "DiagramFilesTests",
      dependencies: [
        "DiagramFiles",
        "CoreDiagram",
        "CoreGeometry",
        "CorePresets",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "CoreLayout",
      dependencies: ["CoreGeometry"],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CoreLayoutTests",
      dependencies: [
        "CoreLayout",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "CoreBehaviour",
      dependencies: [
        "CoreDiagram",
        "CoreGeometry",
        "CoreLayout",
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CoreBehaviourTests",
      dependencies: [
        "CoreBehaviour",
        "CoreDiagram",
        "CoreGeometry",
        "CorePresets",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "CanvasRender",
      dependencies: [
        "CoreBehaviour",
        "CoreDiagram",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "CanvasRenderTests",
      dependencies: [
        "CanvasRender",
        "CoreBehaviour",
        "CoreDiagram",
        "CoreGeometry",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "DiagramPictures",
      dependencies: [
        "CanvasRender",
        "CoreBehaviour",
        "CoreDiagram",
        "DiagramFiles",
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "DiagramPicturesTests",
      dependencies: [
        "DiagramPictures",
        "CanvasRender",
        "CoreDiagram",
        "CoreGeometry",
        "DiagramFiles",
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "MermaidRender",
      resources: [
        .copy("Resources/Mermaid"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "MermaidRenderTests",
      dependencies: ["MermaidRender"],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "AgentPresence",
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "AgentPresenceTests",
      dependencies: ["AgentPresence"],
      swiftSettings: strictSettings,
    ),
  ],
)
