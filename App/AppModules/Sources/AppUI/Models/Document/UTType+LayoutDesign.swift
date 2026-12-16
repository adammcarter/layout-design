import UniformTypeIdentifiers

public extension UTType {
  /// A saved diagram: JSON text with the extension `diagram`, declared by the app.
  static let layoutDesignDiagram = UTType(
    exportedAs: "com.adammcarter.layout-design.diagram",
    conformingTo: .json,
  )
}
