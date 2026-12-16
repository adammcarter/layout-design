import CanvasRender

/// How many pixels to a point a picture is drawn at, so that it is never more than
/// `longestSide` pixels on either side: the client that receives it refuses larger pictures
/// and shrinks big ones anyway.
enum PictureScale: Equatable {
  /// Drawn at this many pixels to a point.
  case drawn(Double)

  /// Too large to draw whole with words that can still be read.
  case tooLarge

  /// The most pixels a picture may have on either side.
  static let longestSide = 2000

  /// Pixels to a point when the picture fits.
  static let finest = 2.0

  /// The fewest pixels to a point at which words can still be read.
  static let coarsest = 0.5

  /// The scale for a picture of this many points: `finest` when both sides fit within
  /// `longestSide` pixels at it, else the scale at which the longer side is exactly
  /// `longestSide` pixels, or too large when that is below `coarsest`. Nil when the size is not
  /// a positive width and height.
  static func choose(
    width: Double,
    height: Double,
  ) -> PictureScale? {
    guard width.isFinite, height.isFinite, width > 0, height > 0 else {
      return nil
    }

    let long = max(width, height)
    let limit = Double(longestSide)
    guard long > limit / finest else {
      return .drawn(finest)
    }
    guard long <= limit / coarsest else {
      return .tooLarge
    }

    // limit / long can land a hair high, and the picture rounds its pixels up.
    var scale = limit / long
    while ScenePicture.pixelCount(ofPoints: long, scale: scale) > longestSide {
      scale = scale.nextDown
    }
    return .drawn(scale)
  }
}
