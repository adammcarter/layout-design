import Testing
@testable import MermaidRender

/// Drawing pauses for a while after several renders within a few minutes left a page busy.
struct MermaidTimeOutBreakerTests {
  private static let minute = Duration.seconds(60)

  @Test
  func `drawing pauses for five minutes after three busy pages within five minutes by default`() {
    let settings = MermaidRendererSettings()

    #expect(settings.timeOutsBeforePause == 3)
    #expect(settings.timeOutWindow == .seconds(300))
    #expect(settings.pauseAfterTimeOuts == .seconds(300))
  }

  @Test
  func `the busy page that reaches the limit opens the breaker until the cool-off ends`() {
    var breaker = MermaidTimeOutBreaker(limit: 2, window: Self.minute, coolOff: Self.minute)

    breaker.recordBusyPage(at: .seconds(10))
    #expect(!breaker.isOpen(at: .seconds(10)))
    breaker.recordBusyPage(at: .seconds(20))

    #expect(breaker.isOpen(at: .seconds(20)))
    #expect(breaker.isOpen(at: .seconds(79)))
    #expect(!breaker.isOpen(at: .seconds(80)))
  }

  /// Nothing but a busy page is recorded, so a picture or any other answer in between leaves
  /// the count as it is.
  @Test
  func `busy pages are counted within the window, whatever came between them`() {
    var breaker = MermaidTimeOutBreaker(limit: 3, window: Self.minute, coolOff: Self.minute)

    breaker.recordBusyPage(at: .seconds(0))
    breaker.recordBusyPage(at: .seconds(30))
    breaker.recordBusyPage(at: .seconds(59))

    #expect(breaker.isOpen(at: .seconds(59)))
  }

  @Test(arguments: [Duration.seconds(60), .seconds(61), .seconds(600)])
  func `a busy page as old as the window no longer counts`(gap: Duration) {
    var breaker = MermaidTimeOutBreaker(limit: 2, window: Self.minute, coolOff: Self.minute)

    breaker.recordBusyPage(at: .zero)
    breaker.recordBusyPage(at: gap)

    #expect(!breaker.isOpen(at: gap))
  }

  /// The pause is as long as the window, so the busy pages that opened the breaker have aged
  /// out when it closes, and counting starts afresh.
  @Test
  func `after the cool-off busy pages are counted afresh`() {
    var breaker = MermaidTimeOutBreaker(limit: 2, window: Self.minute, coolOff: Self.minute)
    breaker.recordBusyPage(at: .zero)
    breaker.recordBusyPage(at: .seconds(1))

    breaker.recordBusyPage(at: .seconds(61))

    #expect(!breaker.isOpen(at: .seconds(61)))
    breaker.recordBusyPage(at: .seconds(62))
    #expect(breaker.isOpen(at: .seconds(62)))
  }
}
