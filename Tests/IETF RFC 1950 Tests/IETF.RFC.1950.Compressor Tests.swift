import Byte
import IETF_RFC_1950
import IETF_RFC_1951
import Testing

@Suite struct `IETF.RFC.1950.Compressor Tests` {
    private static let text = [Byte](utf8: String(repeating: "The quick brown fox jumps over the lazy dog. ", count: 9))

    @Test(arguments: IETF.RFC.`1951`.Level.allCases)
    func `every split into two pieces, and pieces of one byte, give the bytes of the whole`(level: IETF.RFC.`1951`.Level) {
        func stream(_ pieces: [ArraySlice<Byte>]) -> [Byte] {
            var compressor = IETF.RFC.`1950`.Compressor(level: level)
            var output: [Byte] = []
            for piece in pieces { compressor.update(piece, into: &output) }
            compressor.finish(into: &output)
            return output
        }
        let whole = IETF.RFC.`1950`.compress(Self.text, level: level)
        for split in 0...Self.text.count {
            #expect(stream([Self.text[..<split], Self.text[split...]]) == whole)
        }
        #expect(stream(Self.text.indices.map { Self.text[$0...$0] }) == whole)
    }

    @Test func `what was given before a flush is readable after it`() throws {
        var compressor = IETF.RFC.`1950`.Compressor()
        var decompressor = IETF.RFC.`1950`.Decompressor()
        var output: [Byte] = []
        for _ in 0..<3 {
            var stream: [Byte] = []
            compressor.update(Self.text, into: &stream)
            compressor.flush(into: &stream)
            try decompressor.update(stream, into: &output)
        }
        #expect(output == Self.text + Self.text + Self.text)
        #expect(!decompressor.isFinished)
        var end: [Byte] = []
        compressor.finish(into: &end)
        try decompressor.update(end, into: &output)
        #expect(decompressor.isFinished)
    }

    @Test func `the header names the dictionary by its Adler-32`() {
        let dictionary = [Byte](utf8: "Wikipedia")
        var compressor = IETF.RFC.`1950`.Compressor(dictionary: dictionary)
        var stream: [Byte] = []
        compressor.update(dictionary, into: &stream)
        compressor.finish(into: &stream)
        #expect(stream.prefix(6).map(\.underlying) == [0x78, 0xBB, 0x11, 0xE6, 0x03, 0x98])
        #expect(stream.count < IETF.RFC.`1950`.compress(dictionary).count + 4)
    }
}
