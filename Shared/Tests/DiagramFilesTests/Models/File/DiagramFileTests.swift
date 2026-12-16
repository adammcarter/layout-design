import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing

struct DiagramFileTests {
  static let samples: [String] = [
    "empty",
    "rich",
  ]

  static func sample(named name: String) throws -> Diagram {
    name == "empty" ? Sample.empty : try Sample.rich()
  }

  @Test(arguments: samples)
  func `a saved diagram reads back as the same diagram`(name: String) throws {
    let diagram = try Self.sample(named: name)

    #expect(try Sample.roundTrip(diagram) == diagram)
  }

  @Test(arguments: samples)
  func `saved bytes read and saved again are the same bytes`(name: String) throws {
    let bytes = try DiagramFile.encode(Self.sample(named: name))

    let again = try DiagramFile.encode(DiagramFile.decode(bytes))

    #expect(again == bytes)
  }

  @Test(arguments: samples)
  func `the bytes end in one newline and keep slashes as they are`(name: String) throws {
    let text = try Sample.text(of: Self.sample(named: name))

    #expect(text.hasSuffix("}\n"))
    #expect(!text.hasSuffix("\n\n"))
    #expect(!text.contains("\\/"))
  }

  @Test
  func `the format is version 2 with the diagram extension`() {
    #expect(DiagramFile.formatVersion == 2)
    #expect(DiagramFile.fileExtension == "diagram")
  }

  @Test
  func `numbers come back bit for bit`() throws {
    var shape = try Sample.shape("a", form: .rectangle)
    shape.fill = DiagramColor(red: 195.0 / 255, green: 1.0 / 3, blue: 0.1 + 0.2, opacity: 0.12)
    shape.outline.width = 1.25
    shape.position = DiagramPosition(
      point: Point(x: 0.1 + 0.2, y: 1.0 / 3),
      isPlacedByPerson: false,
    )

    let read = try #require(Sample.roundTrip(Sample.diagram(holding: shape)).shapes.first)

    #expect(read.fill?.red.bitPattern == shape.fill?.red.bitPattern)
    #expect(read.fill?.green.bitPattern == shape.fill?.green.bitPattern)
    #expect(read.fill?.blue.bitPattern == shape.fill?.blue.bitPattern)
    #expect(read.fill?.opacity.bitPattern == shape.fill?.opacity.bitPattern)
    #expect(read.outline.width.bitPattern == shape.outline.width.bitPattern)
    #expect(read.position?.point.x.bitPattern == shape.position?.point.x.bitPattern)
    #expect(read.position?.point.y.bitPattern == shape.position?.point.y.bitPattern)
  }

  @Test
  func `a shape that saves no colours is written without them and reads back with none`() throws {
    var shape = try Sample.shape("a", form: .rectangle)
    shape.fill = nil
    shape.outline.color = nil

    let text = try Sample.text(of: Sample.diagram(holding: shape))
    let read = try #require(Sample.roundTrip(Sample.diagram(holding: shape)).shapes.first)

    #expect(!text.contains("\"fill\""))
    #expect(!text.contains("\"color\""))
    #expect(read.fill == nil)
    #expect(read.outline.color == nil)
    #expect(read.outline == shape.outline)
  }

  @Test
  func `a line that saves no colour is written without one and reads back with none`() throws {
    let rich = try Sample.rich()
    let plain = rich.connectors.map { connector in
      var plain = connector
      plain.line.color = nil
      return plain
    }
    let saved = try Diagram(
      title: rich.title,
      direction: rich.direction,
      shapes: rich.shapes,
      connectors: plain,
      notes: rich.notes,
    )

    let read = try Sample.roundTrip(saved)

    #expect(!read.connectors.isEmpty)
    #expect(read.connectors == plain)
    #expect(read.connectors.allSatisfy { connector in
      connector.line.color == nil
    })
  }

  @Test
  func `empty text, absent values, badges and crossings out are left out`() throws {
    let shape = try Sample.shape("a", form: .rectangle)

    let text = try Sample.text(of: Sample.diagram(holding: shape))

    for key in [
      "subtitle",
      "detail",
      "badge",
      "crossedOut",
      "icon",
      "container",
      "position",
      "size",
      "presetName",
    ] {
      #expect(!text.contains("\"\(key)\""), "\(key) was written")
    }
  }

  @Test
  func `an empty string written out reads the same as one left out`() throws {
    let plain = Sample.fileText(shapes: [Sample.shapeText()])
    let withEmpty = Sample.fileText(shapes: [Sample.shapeText(#","subtitle":"","detail":"""#)])

    let read = try DiagramFile.decode(withEmpty)

    #expect(try read == (DiagramFile.decode(plain)))
    #expect(read.shapes.first?.subtitle == "")
  }

  @Test
  func `a missing optional reads as nothing`() throws {
    let read = try DiagramFile.decode(Sample.fileText(shapes: [Sample.shapeText()]))
    let shape = try #require(read.shapes.first)

    #expect(shape.icon == nil)
    #expect(shape.position == nil)
  }

  @Test
  func `a file whose items carry a badge or a crossing out opens, and saves without them`() throws {
    let oldBadge = #","badge":{"text":"NEW","color":"# + Sample.colorText + "}"
    let plain = Sample.fileText(
      shapes: [Sample.shapeText()],
      connectors: [Sample.connectorText()],
    )
    let old = Sample.fileText(
      shapes: [Sample.shapeText(oldBadge + #","crossedOut":true"#)],
      connectors: [Sample.connectorText(#","badge":"not a badge","crossedOut":1"#)],
    )

    let read = try DiagramFile.decode(old)
    let saved = try #require(String(bytes: DiagramFile.encode(read), encoding: .utf8))

    #expect(try read == DiagramFile.decode(plain))
    #expect(!saved.contains("badge"))
    #expect(!saved.contains("crossedOut"))
  }

  @Test
  func `the golden file is spelled exactly`() throws {
    var api = try Sample.shape("api", form: .rectangle, icon: .hexagon)
    api.position = DiagramPosition(point: Point(x: 10, y: 20.5), isPlacedByPerson: true)
    let store = try Sample.shape("store", form: .ellipse)
    let reads = try Sample.connector("api--store", from: "api", to: "store", pattern: .dashed)
    let note = try DiagramNote(
      id: Sample.identifier("note-1"),
      text: "Hi",
      pinnedTo: Sample.identifier("api"),
      position: nil,
    )
    let diagram = try Diagram(
      title: "Golden",
      direction: .right,
      shapes: [api, store],
      connectors: [reads],
      notes: [note],
    )

    let text = try Sample.text(of: diagram)

    #expect(text == Self.golden)
  }

  static let golden = """
  {
    "connectors" : [
      {
        "endHead" : "filled",
        "from" : "api",
        "id" : "api--store",
        "line" : {
          "color" : {
            "blue" : 0.6,
            "green" : 0.4,
            "opacity" : 1,
            "red" : 0.2
          },
          "pattern" : "dashed",
          "width" : 1.5
        },
        "to" : "store"
      }
    ],
    "direction" : "right",
    "format" : 2,
    "notes" : [
      {
        "id" : "note-1",
        "pinnedTo" : "api",
        "text" : "Hi"
      }
    ],
    "shapes" : [
      {
        "cornerRadius" : 8,
        "fill" : {
          "blue" : 0.6,
          "green" : 0.4,
          "opacity" : 1,
          "red" : 0.2
        },
        "form" : "rectangle",
        "icon" : "hexagon",
        "id" : "api",
        "outline" : {
          "color" : {
            "blue" : 0.6,
            "green" : 0.4,
            "opacity" : 1,
            "red" : 0.2
          },
          "pattern" : "solid",
          "width" : 1.5
        },
        "position" : {
          "placedByPerson" : true,
          "x" : 10,
          "y" : 20.5
        },
        "title" : "Title api"
      },
      {
        "cornerRadius" : 8,
        "fill" : {
          "blue" : 0.6,
          "green" : 0.4,
          "opacity" : 1,
          "red" : 0.2
        },
        "form" : "ellipse",
        "id" : "store",
        "outline" : {
          "color" : {
            "blue" : 0.6,
            "green" : 0.4,
            "opacity" : 1,
            "red" : 0.2
          },
          "pattern" : "solid",
          "width" : 1.5
        },
        "title" : "Title store"
      }
    ],
    "title" : "Golden"
  }

  """
}
