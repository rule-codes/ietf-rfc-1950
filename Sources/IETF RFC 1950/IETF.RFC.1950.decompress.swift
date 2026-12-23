public import Byte
public import IETF_RFC_1951

extension IETF.RFC.`1950` {

    public static func decompress<Input, Output>(
        _ input: Input,
        into output: inout Output,
        window: IETF.RFC.`1951`.Window = .largest
    ) throws(Error)
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        let input = Array(input)
        try Header.check(input)
        var decompressor = Decompressor(window: window)
        let end = try decompressor.update(input, into: &output)
        try decompressor.finish()
        guard end == input.endIndex else {
            throw .trailingBytes
        }
    }

    public static func decompress<Bytes>(
        _ input: Bytes,
        window: IETF.RFC.`1951`.Window = .largest
    ) throws(Error) -> [Byte] where Bytes: Swift::Collection, Bytes.Element == Byte {
        var output: [Byte] = []
        try decompress(input, into: &output, window: window)
        return output
    }
}
