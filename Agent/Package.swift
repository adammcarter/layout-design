// swift-tools-version: 6.2

import PackageDescription

let strictSettings: [SwiftSetting] = [
  .unsafeFlags(["-warnings-as-errors"]),
]

let package = Package(
  name: "Agent",
  platforms: [
    .macOS("27.0"),
  ],
  products: [
    .executable(
      name: "canvas",
      targets: ["canvas"],
    ),
  ],
  dependencies: [
    .package(path: "../Shared"),
    .package(
      url: "https://github.com/modelcontextprotocol/swift-sdk.git",
      from: "0.12.1",
    ),
    .package(
      url: "https://github.com/apple/swift-argument-parser.git",
      from: "1.8.2",
    ),
  ],
  targets: [
    .target(
      name: "AgentMCP",
      dependencies: [
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CorePresets", package: "Shared"),
        .product(name: "CoreBehaviour", package: "Shared"),
        .product(name: "DiagramFiles", package: "Shared"),
        .product(name: "CanvasRender", package: "Shared"),
        .product(name: "DiagramPictures", package: "Shared"),
        .product(name: "CoreGeometry", package: "Shared"),
        .product(name: "MermaidRender", package: "Shared"),
        .product(name: "AgentPresence", package: "Shared"),
        .product(name: "MCP", package: "swift-sdk"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "AgentMCPTests",
      dependencies: [
        "AgentMCP",
        .product(name: "CoreGeometry", package: "Shared"),
        .product(name: "CoreDiagram", package: "Shared"),
        .product(name: "CorePresets", package: "Shared"),
        .product(name: "DiagramFiles", package: "Shared"),
        .product(name: "MermaidRender", package: "Shared"),
        .product(name: "AgentPresence", package: "Shared"),
        .product(name: "MCP", package: "swift-sdk"),
      ],
      swiftSettings: strictSettings,
    ),
    .target(
      name: "AgentCLI",
      dependencies: [
        "AgentMCP",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "AgentCLITests",
      dependencies: [
        "AgentCLI",
        "AgentMCP",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ],
      swiftSettings: strictSettings,
    ),
    .executableTarget(
      name: "canvas",
      dependencies: [
        "AgentCLI",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ],
      swiftSettings: strictSettings,
    ),
    .testTarget(
      name: "canvasTests",
      dependencies: [
        "canvas",
        "AgentMCP",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
        .product(name: "MCP", package: "swift-sdk"),
      ],
      swiftSettings: strictSettings,
    ),
  ],
)
