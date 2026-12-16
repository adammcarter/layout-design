extension Decoder {
  /// Refuses the object if it holds a field the format does not know, naming the first such
  /// field in alphabetical order. A field's name is the file's text, so it is named only when
  /// it is a plain word; otherwise the place of the object holding it is named instead. The
  /// ignored names are let through unread.
  func rejectUnknownFields<Key: CodingKey & CaseIterable>(
    besides _: Key.Type,
    ignoring ignoredNames: Set<String> = [],
  ) throws {
    let container = try container(keyedBy: FileKey.self)
    let knownNames = Set(Key.allCases.map(\.stringValue)).union(ignoredNames)
    let unknownNames = container.allKeys.map(\.stringValue).filter { name in
      !knownNames.contains(name)
    }

    guard let first = unknownNames.min() else {
      return
    }

    guard FilePath.isPlainWord(first) else {
      let holder = FilePath.describe(codingPath)
      throw DiagramFileError.unknownField(holder.isEmpty ? "top level" : holder)
    }

    throw DiagramFileError.unknownField(
      FilePath.describe(codingPath + [FileKey(stringValue: first)]),
    )
  }
}
