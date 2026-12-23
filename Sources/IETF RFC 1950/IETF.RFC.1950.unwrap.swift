public import Byte

extension IETF.RFC.`1950` {

    public static func unwrap<Input>(
        _ input: Input
    ) throws(Error) -> ArraySlice<Byte> where Input: Swift::Collection, Input.Element == Byte {
        let input = Array(input)
        _ = try Header.window(of: input)
        return input[2..<(input.count - 4)]
    }
}
