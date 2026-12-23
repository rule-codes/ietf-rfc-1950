internal import Binary
public import Byte
public import IETF_RFC_1951

extension IETF.RFC.`1950` {

    public static func wrap<Deflated, Original, Output>(
        deflated: Deflated,
        level: IETF.RFC.`1951`.Level,
        window: IETF.RFC.`1951`.Window = .largest,
        originalData: Original,
        into output: inout Output
    )
    where
        Deflated: Swift::Collection,
        Deflated.Element == Byte,
        Original: Swift::Collection,
        Original.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        Header(window: window, level: level, dictionary: nil).write(into: &output)

        output.append(contentsOf: deflated)

        let checksum = Adler32.checksum(originalData)
        checksum.bytes(into: &output, endianness: .big)
    }
}
