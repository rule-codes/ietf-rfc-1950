import Byte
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
}
