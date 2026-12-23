import Byte
import IETF_RFC_1951
import Testing

@testable import IETF_RFC_1950

extension `IETF.RFC.1950 Tests` {
    @Suite struct Decompress {
        @Suite struct `Edge Case` {}
    }
}

extension `IETF.RFC.1950 Tests`.Decompress.`Edge Case` {
    @Test
    func `decompress appends to a non-empty output buffer`() throws {
        let payload = [Byte](utf8: "Hello, World!")
        let compressed = IETF.RFC.`1950`.compress(payload)

        var output: [Byte] = [Byte(0xDE), Byte(0xAD), Byte(0xBE)]
        try IETF.RFC.`1950`.decompress(compressed, into: &output)

        #expect(output == [Byte(0xDE), Byte(0xAD), Byte(0xBE)] + payload)
    }

    @Test
    func `decompress into empty buffer still verifies checksum`() throws {
        let payload = [Byte](repeating: Byte(0x41), count: 64)
        var compressed = IETF.RFC.`1950`.compress(payload)

        let last = compressed.index(before: compressed.endIndex)
        compressed[last] = Byte(compressed[last].underlying &+ 1)

        var output: [Byte] = []
        #expect(throws: IETF.RFC.`1950`.Error.self) {
            try IETF.RFC.`1950`.decompress(compressed, into: &output)
        }
    }

    private static let text = [Byte](utf8: String(repeating: "lorem ipsum dolor ", count: 30))

    @Test(arguments: IETF.RFC.`1951`.Level.allCases)
    func `bytes after the checksum are refused`(level: IETF.RFC.`1951`.Level) throws {
        let stream = IETF.RFC.`1950`.compress(Self.text, level: level)
        #expect(try IETF.RFC.`1950`.decompress(stream) == Self.text)
        for extra in [[Byte(0)], Array(stream.suffix(4)), stream] {
            #expect(throws: IETF.RFC.`1950`.Error.trailingBytes) { try IETF.RFC.`1950`.decompress(stream + extra) }
        }
    }

    @Test func `the checksum is read where the data ended`() {
        let stream = IETF.RFC.`1950`.compress(Self.text)
        for missing in 1...4 {
            #expect(throws: IETF.RFC.`1950`.Error.tooShort) {
                try IETF.RFC.`1950`.decompress(stream.dropLast(missing))
            }
        }
    }

    @Test func `output is appended, and the checksum covers the new bytes only`() throws {
        var output = [Byte(1), Byte(2)]
        try IETF.RFC.`1950`.decompress(IETF.RFC.`1950`.compress(Self.text).dropFirst(0), into: &output)
        #expect(output == [Byte(1), Byte(2)] + Self.text)
    }
}
