import CoreBehaviour
import CoreDiagram
import Testing

/// Large drawings draw the same on every build: a sample of 60, 100 or 200 boxes, and each step
/// of a seeded series of moves and edits on it, draws exactly the scene recorded for it.
struct DiagramSceneLargeRoutingTests {
  @Test(arguments: [
    (60, LargeSample.Kind.linked, [
      7_230_349_597_602_004_139, 6_844_988_939_648_967_295, 5_145_256_099_037_148_513,
      12_942_782_269_579_862_917, 16_150_191_326_625_925_646, 1_769_512_522_195_710_233,
    ] as [UInt64]),
    (100, .linked, [
      3_926_217_687_881_263_495, 12_364_723_637_396_046_615, 9_619_039_875_641_349_013,
      214_835_913_204_492_614, 15_880_818_649_390_990_440, 4_613_397_184_456_616_684,
    ]),
    (200, .linked, [
      17_118_170_687_404_776_851, 14_156_317_324_986_303_866, 773_526_896_120_186_343,
      15_903_057_938_700_254_008, 227_467_956_783_347_674, 1_442_615_583_612_887_780,
    ]),
    (200, .loose, [
      7_778_528_433_538_886_537, 7_238_675_772_531_878_914, 12_307_958_914_440_141_251,
      15_248_814_063_362_255_405, 17_161_340_017_536_958_484, 13_639_742_487_897_075_993,
    ]),
  ])
  func `a large drawing and each step of a series of edits on it draw as recorded`(
    count: Int,
    kind: LargeSample.Kind,
    recorded: [UInt64],
  ) throws {
    let measurer = FixedWidthMeasurer()
    var diagram = try LargeSample.placed(count: count, kind: kind, measurer: measurer)
    var random = SeededRandom(seed: UInt64(count))
    var drawn = [SceneFingerprint(DiagramScene(diagram: diagram, measurer: measurer)).value]

    for step in 0 ..< 5 {
      diagram = try diagram.applying(LargeSample.edits(step: step, on: diagram, random: &random))
      drawn.append(SceneFingerprint(DiagramScene(diagram: diagram, measurer: measurer)).value)
    }

    #expect(drawn == recorded)
  }
}
