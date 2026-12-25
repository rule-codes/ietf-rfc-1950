import Byte
import IETF_RFC_1950
import IETF_RFC_1951
import Testing

@Suite struct `IETF.RFC.1950.Decompressor Tests` {
    private static let text = [Byte](utf8: String(repeating: "lorem ipsum dolor ", count: 20))
    private static let dictionary = [Byte](utf8: "The quick brown fox jumps over the lazy dog. ")
    private static let input = [Byte](utf8: "The lazy dog jumps over the quick brown fox. The quick brown fox")

    private static let known: [Byte] = [
        0x78, 0xF9, 0x7C, 0x0C, 0x10, 0x28, 0x0B, 0x41, 0xE2, 0xA1, 0xAB, 0x42, 0x33, 0x04, 0xA2, 0x18, 0x4D, 0x10, 0x00, 0xF0,
        0x58, 0x17, 0x3B,
    ].map { Byte($0) }

    @Test func `every split into two pieces is read, to its end`() throws {
        let stream = IETF.RFC.`1950`.compress(Self.text)
        let more = stream + [Byte(1), Byte(2)]
        for split in 0..<stream.count {
            var decompressor = IETF.RFC.`1950`.Decompressor()
            var output: [Byte] = []
            #expect(try decompressor.update(more[..<split], into: &output) == split)
            #expect(!decompressor.isFinished)
            #expect(try decompressor.update(more[split...], into: &output) == stream.count)
            #expect(decompressor.isFinished)
            try decompressor.finish()
            #expect(output == Self.text)
        }
    }

    @Test func `pieces of one byte are read, and a stream cut short is an error only at the end`() throws {
        var decompressor = IETF.RFC.`1950`.Decompressor()
        var output: [Byte] = []
        for byte in IETF.RFC.`1950`.compress(Self.text) {
            #expect(throws: IETF.RFC.`1950`.Error.self) { try decompressor.finish() }
            try decompressor.update([byte], into: &output)
        }
        try decompressor.finish()
        #expect(output == Self.text)
    }

    @Test func `the checksum runs over all pieces, and its mismatch stays`() {
        var stream = IETF.RFC.`1950`.compress(Self.text)
        let last = stream.index(before: stream.endIndex)
        stream[last] = Byte(stream[last].underlying ^ 1)
        var decompressor = IETF.RFC.`1950`.Decompressor()
        var output: [Byte] = []
        #expect(throws: IETF.RFC.`1950`.Error.self) {
            for byte in stream { try decompressor.update([byte], into: &output) }
        }
        #expect(output == Self.text)
        #expect(throws: IETF.RFC.`1950`.Error.self) { try decompressor.finish() }
    }

    @Test func `a stream that zlib wrote with a dictionary is read with it`() throws {
        var decompressor = IETF.RFC.`1950`.Decompressor(dictionary: Self.dictionary)
        var output: [Byte] = []
        for byte in Self.known { try decompressor.update([byte], into: &output) }
        try decompressor.finish()
        #expect(output == Self.input)
    }

    @Test func `a stream written with a dictionary needs that dictionary`() {
        let expected = IETF.RFC.`1950`.Adler32.checksum(Self.dictionary)
        let actual = IETF.RFC.`1950`.Adler32.checksum(Self.text)
        var output: [Byte] = []
        #expect(throws: IETF.RFC.`1950`.Error.presetDictionaryRequired) { try IETF.RFC.`1950`.decompress(Self.known) }
        var other = IETF.RFC.`1950`.Decompressor(dictionary: Self.text)
        #expect(throws: IETF.RFC.`1950`.Error.dictionaryMismatch(expected: expected, actual: actual)) {
            try other.update(Self.known, into: &output)
        }
        #expect(output.isEmpty)
    }

    @Test(arguments: IETF.RFC.`1951`.Level.allCases)
    func `each level writes with a dictionary what is read with it, and a stream without one is read too`(
        level: IETF.RFC.`1951`.Level
    ) throws {
        var compressor = IETF.RFC.`1950`.Compressor(level: level, dictionary: Self.dictionary)
        var stream: [Byte] = []
        compressor.update(Self.input, into: &stream)
        compressor.finish(into: &stream)
        for stream in [stream, IETF.RFC.`1950`.compress(Self.input, level: level)] {
            var decompressor = IETF.RFC.`1950`.Decompressor(dictionary: Self.dictionary)
            var output: [Byte] = []
            try decompressor.update(stream, into: &output)
            try decompressor.finish()
            #expect(output == Self.input)
        }
    }
}

extension `IETF.RFC.1950.Decompressor Tests` {
    @Test(arguments: [1, 5, 100] as [Cardinal])
    func `a stream cut at every byte gives the same bytes under a bound`(maximum: Cardinal) throws {
        let stream = IETF.RFC.`1950`.compress(Self.text)
        for split in 0...stream.count {
            var decompressor = IETF.RFC.`1950`.Decompressor()
            var output: [Byte] = []
            for var piece in [stream[..<split], stream[split...]] {
                repeat {
                    var handed: [Byte] = []
                    piece = piece[try decompressor.update(piece, into: &handed, maximum: maximum)...]
                    #expect(handed.count <= Int(clamping: maximum))
                    output += handed
                } while decompressor.status == .outputWaiting
                #expect(piece.isEmpty)
            }
            #expect(decompressor.status == .finished)
            try decompressor.finish()
            #expect(output == Self.text)
        }
    }
}
