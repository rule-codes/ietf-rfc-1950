import Byte
import IETF_RFC_1950
import IETF_RFC_1951
import Testing

@Suite struct `IETF.RFC.1950.Header Tests` {
    private static let text = [Byte](utf8: String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 40))

    @Test(arguments: UInt8(8)...15)
    func `the header states the window that compress was given`(bits: UInt8) throws {
        let window = try IETF.RFC.`1951`.Window(bits: bits)
        for level in IETF.RFC.`1951`.Level.allCases {
            let stream = IETF.RFC.`1950`.compress(Self.text, level: level, window: window)
            #expect(stream[0].underlying == (bits - 8) << 4 | 8)
            #expect((Int(stream[0].underlying) * 256 + Int(stream[1].underlying)) % 31 == 0)
            #expect(try IETF.RFC.`1950`.decompress(stream, window: window) == Self.text)
        }
    }

    @Test func `the headers zlib writes for its levels are written`() {
        let headers = [IETF.RFC.`1951`.Level.fast, .balanced, .best].map {
            IETF.RFC.`1950`.compress(Self.text, level: $0).prefix(2).map(\.underlying)
        }
        #expect(headers == [[0x78, 0x5E], [0x78, 0x9C], [0x78, 0xDA]])
    }

    @Test func `a stated window larger than accepted is refused`() throws {
        let stream = IETF.RFC.`1950`.compress(Self.text)
        let accepted = try IETF.RFC.`1951`.Window(bits: 14)
        #expect(throws: IETF.RFC.`1950`.Error.windowTooLarge(.largest)) {
            try IETF.RFC.`1950`.decompress(stream, window: accepted)
        }
    }

    @Test func `a distance beyond the stated window is refused`() {
        let half = (0..<300).map { Byte(UInt8(truncatingIfNeeded: $0 * $0 / 7 + $0)) }
        let deflated = IETF.RFC.`1951`.compress(half + half)
        var stream: [Byte] = []
        IETF.RFC.`1950`.wrap(deflated: deflated, level: .balanced, window: .smallest, originalData: half + half, into: &stream)
        #expect(throws: IETF.RFC.`1950`.Error.deflateError(.distanceBeyondWindow)) {
            try IETF.RFC.`1950`.decompress(stream)
        }
    }
}
