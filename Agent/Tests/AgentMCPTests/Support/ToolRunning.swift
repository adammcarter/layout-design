import CoreDiagram
import DiagramFiles
import Foundation
import MCP
import MermaidRender
import Testing
@testable import AgentMCP

/// A runner over real files in the project folder, with a shower that opens nothing.
func makeRunner(
  project: URL,
  shower: any DiagramShowing = MockDiagramShower(),
  lister: any FolderListing = FileSystemFolderLister(),
  seen: any SeenDiagramStoring = MockSeenDiagrams(),
  picturer: any DiagramPicturing = ScenePictureDrawer(),
  renderer: any MermaidRendering = MockMermaidRenderer(),
  clock: any Clock<Duration> = ContinuousClock(),
  mermaidAnswers: MermaidAnswerCache = MermaidAnswerCache(),
) -> AgentToolRunner {
  AgentToolRunner(
    files: CoordinatedDiagramFile(),
    folders: FileSystemFolderMaker(),
    lister: lister,
    shower: shower,
    seen: seen,
    picturer: picturer,
    renderer: renderer,
    project: ProjectEnvironment(
      variables: [ProjectEnvironment.projectVariable: project.path],
      workingDirectory: URL(fileURLWithPath: "/nonexistent", isDirectory: true),
    ),
    clock: clock,
    mermaidAnswers: mermaidAnswers,
  )
}

/// The file a diagram of the name lives in, in the project folder.
func diagramFile(
  _ name: String,
  in project: URL,
) -> URL {
  project.appending(path: "diagrams/\(name).diagram")
}

/// Saves the diagram where the runner looks for a diagram of the name.
func save(
  _ diagram: Diagram,
  as name: String,
  in project: URL,
) throws {
  let file = diagramFile(name, in: project)
  try FileManager.default.createDirectory(
    at: file.deletingLastPathComponent(),
    withIntermediateDirectories: true,
  )
  try DiagramFile.write(diagram, to: file)
}

/// The diagram in the file the runner keeps for the name.
func savedDiagram(
  _ name: String,
  in project: URL,
) throws -> Diagram {
  try DiagramFile.read(contentsOf: diagramFile(name, in: project))
}

/// The text of a result's one content block.
func text(of result: CallTool.Result) throws -> String {
  let texts = result.content.compactMap { content -> String? in
    guard case let .text(text, _, _) = content else {
      return nil
    }

    return text
  }
  return try #require(texts.first)
}

/// The data and type of a result's one image block, or nil when it has none.
func image(of result: CallTool.Result) -> (data: String, mimeType: String)? {
  result.content.lazy.compactMap { content -> (data: String, mimeType: String)? in
    guard case let .image(data, mimeType, _, _) = content else {
      return nil
    }

    return (data, mimeType)
  }.first
}

/// A JSON text parsed into a value.
func value(ofJSON text: String) throws -> Value {
  try JSONDecoder().decode(Value.self, from: Data(text.utf8))
}

/// A project folder holding the diagram, saved under the name.
func project(
  holding diagram: Diagram,
  as name: String,
) throws -> TemporaryFolder {
  let project = try TemporaryFolder()
  try save(diagram, as: name, in: project.url)
  return project
}

/// The diagram of the name as get_diagram reads it back, field by field.
func readout(
  _ name: String,
  with runner: AgentToolRunner,
) async throws -> [String: Value] {
  let result = try await runner.run(toolName: "get_diagram", arguments: ["diagram": .string(name)])
  return try #require(value(ofJSON: text(of: result)).objectValue)
}

/// The bytes of the file the runner keeps for the diagram of the name.
func savedBytes(
  _ name: String,
  in project: URL,
) throws -> Data {
  try Data(contentsOf: diagramFile(name, in: project))
}

/// An id, for tests; fails the test when the text is not one.
func identifier(_ text: String) throws -> ItemIdentifier {
  try ItemIdentifier(validating: text)
}
