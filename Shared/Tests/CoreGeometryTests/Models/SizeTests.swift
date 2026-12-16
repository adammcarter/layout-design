import CoreGeometry
import Testing

struct SizeTests {
  @Test
  func `zero has no width and no height`() {
    #expect(Size.zero == Size(width: 0, height: 0))
  }

  @Test
  func `equal dimensions make equal sizes`() {
    #expect(Size(width: 2, height: 3) == Size(width: 2, height: 3))
    #expect(Size(width: 2, height: 3) != Size(width: 3, height: 2))
  }

  @Test
  func `equal sizes hash alike`() {
    let sizes: Set = [
      Size(width: 5, height: 6),
      Size(width: 5, height: 6),
    ]

    #expect(sizes.count == 1)
  }
}
