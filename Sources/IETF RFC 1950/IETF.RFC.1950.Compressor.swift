internal import Binary
public import Byte
public import IETF_RFC_1951

extension IETF.RFC.`1950` {

    public struct Compressor: Sendable {

        private var deflate: IETF.RFC.`1951`.Compressor
        private var checksum = Adler32()
        private var header: Header?

        public init(level: IETF.RFC.`1951`.Level = .balanced, window: IETF.RFC.`1951`.Window = .largest) {
            deflate = IETF.RFC.`1951`.Compressor(level: level, window: window)
            header = Header(window: window, level: level, dictionary: nil)
        }

        public init<Bytes>(
            level: IETF.RFC.`1951`.Level = .balanced,
            window: IETF.RFC.`1951`.Window = .largest,
            dictionary: Bytes
        ) where Bytes: Swift::Collection, Bytes.Element == Byte {
            deflate = IETF.RFC.`1951`.Compressor(level: level, window: window, dictionary: dictionary)
            header = Header(window: window, level: level, dictionary: Adler32.checksum(dictionary))
        }
    }
}

extension IETF.RFC.`1950`.Compressor {

    public mutating func update<Input, Output>(_ input: Input, into output: inout Output)
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        writeHeader(into: &output)
        checksum.update(input)
        deflate.update(input, into: &output)
    }

    public mutating func flush<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        writeHeader(into: &output)
        deflate.flush(into: &output)
    }

    public consuming func finish<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        writeHeader(into: &output)
        deflate.finish(into: &output)
        checksum.value.bytes(into: &output, endianness: .big)
    }

    private mutating func writeHeader<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        header?.write(into: &output)
        header = nil
    }
}
