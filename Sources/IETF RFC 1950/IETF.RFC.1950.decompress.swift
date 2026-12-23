internal import Binary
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
        let stated = try Header.window(of: input)
        guard stated <= window else {
            throw .windowTooLarge(stated)
        }

        let preexistingCount = output.count
        let end: Int
        do throws(IETF.RFC.`1951`.Error) {
            end = try IETF.RFC.`1951`.decompress(input[2...], into: &output, window: stated)
        } catch {
            throw .deflateError(error)
        }

        let trailer = input[end...]
        guard let expected = UInt32(bytes: trailer.prefix(4), endianness: .big) else {
            throw .tooShort
        }
        guard trailer.count == 4 else {
            throw .trailingBytes
        }

        let actual = Adler32.checksum(output.dropFirst(preexistingCount))
        guard expected == actual else {
            throw .checksumMismatch(expected: expected, actual: actual)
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
