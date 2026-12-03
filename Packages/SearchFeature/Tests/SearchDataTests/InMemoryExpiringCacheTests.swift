@testable import SearchData
import Testing

@Suite("InMemoryExpiringCache", .tags(.cache))
struct InMemoryExpiringCacheTests {
    private let clock = ManualClock()
    private let timeToLive: Duration = .seconds(300)

    private func makeSUT() -> InMemoryExpiringCache<String, Int> {
        InMemoryExpiringCache(timeToLive: timeToLive, now: { [clock] in clock.now })
    }

    @Test
    func `Returns nil for a key that was never stored`() async {
        let sut = makeSUT()

        #expect(await sut.value(forKey: "queen") == nil)
    }

    @Test
    func `Returns the stored value while it has not expired`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")

        clock.advance(by: timeToLive - .seconds(1))

        #expect(await sut.value(forKey: "queen") == 1)
    }

    @Test
    func `Returns nil once the time to live has elapsed`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")

        clock.advance(by: timeToLive)

        #expect(await sut.value(forKey: "queen") == nil)
    }

    @Test
    func `Storing a value again replaces it and restarts its time to live`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")
        clock.advance(by: .seconds(200))

        await sut.setValue(2, forKey: "queen")
        clock.advance(by: .seconds(200))

        #expect(await sut.value(forKey: "queen") == 2)
    }

    @Test
    func `Keys expire independently`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")
        clock.advance(by: .seconds(200))
        await sut.setValue(2, forKey: "abba")

        clock.advance(by: .seconds(200))

        #expect(await sut.value(forKey: "queen") == nil)
        #expect(await sut.value(forKey: "abba") == 2)
    }

    @Test
    func `Expired entries are evicted when new values are stored`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")
        await sut.setValue(2, forKey: "abba")
        clock.advance(by: timeToLive)

        await sut.setValue(3, forKey: "u2")

        #expect(await sut.entryCount == 1)
    }

    @Test
    func `Removing all values empties the cache`() async {
        let sut = makeSUT()
        await sut.setValue(1, forKey: "queen")

        await sut.removeAllValues()

        #expect(await sut.value(forKey: "queen") == nil)
    }
}
