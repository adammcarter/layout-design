/// What the text control over an item being edited in place reported: a change of its text,
/// or how the edit ended.
public enum TextEditOutcome: Equatable, Sendable {
  /// The person finished editing, with the control holding this text: Return, or a click
  /// anywhere else.
  case ended(text: String)

  /// The person cancelled with Escape: the text stays as it was.
  case cancelled

  /// The person changed the text, which the control now holds; the edit goes on.
  case changed(text: String)
}
