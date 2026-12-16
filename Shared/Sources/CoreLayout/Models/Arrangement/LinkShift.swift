/// Where across the flow a link's ends lie on its two boxes, each as a share of its box's
/// breadth from the box's middle, from -0.5 to 0.5: none for an end on a box itself, and for
/// a link that ends inside a group, where in the group the box it ends at sits.
struct LinkShift: Equatable {
  /// The shift of the end the link starts at.
  var from: Double

  /// The shift of the end the link ends at.
  var to: Double
}
