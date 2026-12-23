public import Byte

extension IETF.RFC.`1950` {

    public static func unwrap<Input>(
        _ input: Input
    ) throws(Error) -> ArraySlice<Byte> where Input: Swift::Collection, Input.Element == Byte {
        let input = Array(input)
        try Header.check(input)
        guard try !Header.read(input[0].underlying, input[1].underlying).hasDictionary else {
            throw .presetDictionaryRequired
        }
        return input[2..<(input.count - 4)]
    }
}
