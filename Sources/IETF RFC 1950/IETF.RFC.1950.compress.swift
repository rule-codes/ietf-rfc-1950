internal import Binary
public import Byte
public import IETF_RFC_1951

extension IETF.RFC.`1950` {

    public static func compress<Input, Output>(
        _ input: Input,
        into output: inout Output,
        level: IETF.RFC.`1951`.Level = .balanced,
        window: IETF.RFC.`1951`.Window = .largest
    )
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        let inputArray = Array(input)

        Header(window: window, level: level).write(into: &output)

        IETF.RFC.`1951`.compress(inputArray, into: &output, level: level, window: window)

        let checksum = Adler32.checksum(inputArray)
        checksum.bytes(into: &output, endianness: .big)
    }

    public static func compress<Bytes>(
        _ input: Bytes,
        level: IETF.RFC.`1951`.Level = .balanced,
        window: IETF.RFC.`1951`.Window = .largest
    ) -> [Byte] where Bytes: Swift::Collection, Bytes.Element == Byte {
        var output: [Byte] = []
        compress(input, into: &output, level: level, window: window)
        return output
    }
}
