/// Only the file's format number, read before anything else in the file is looked at.
struct FormatRecord: Decodable {
  let format: Int
}
