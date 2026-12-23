internal import Binary
internal import Byte
internal import IETF_RFC_1951

extension IETF.RFC.`1950` {

    struct Header {

        let window: IETF.RFC.`1951`.Window
        let level: IETF.RFC.`1951`.Level
    }
}

extension IETF.RFC.`1950`.Header {

    func write<Output: RangeReplaceableCollection>(into output: inout Output) where Output.Element == Byte {
        let method = (window.bits - 8) << 4 | 8
        let flags: UInt8 =
            switch level {
            case .none: 0 << 6
            case .fast: 1 << 6
            case .balanced: 2 << 6
            case .best: 3 << 6
            }
        let value = UInt16(method) << 8 | UInt16(flags)
        output.append(Byte(method))
        output.append(Byte(flags | UInt8((31 - value % 31) % 31)))
    }

    static func window(
        of input: [Byte]
    ) throws(IETF.RFC.`1950`.Error) -> IETF.RFC.`1951`.Window {
        guard !input.isEmpty else {
            throw .empty
        }
        guard input.count >= 6 else {
            throw .tooShort
        }
        let method = input[0].underlying
        let flags = input[1].underlying
        guard method & 0x0F == 8 else {
            throw .invalidCompressionMethod(Byte(method & 0x0F))
        }
        let window: IETF.RFC.`1951`.Window
        do throws(IETF.RFC.`1951`.Error) {
            window = try IETF.RFC.`1951`.Window(bits: method >> 4 + 8)
        } catch {
            throw .invalidWindowSize(Byte(method >> 4))
        }
        guard (UInt16(method) << 8 | UInt16(flags)) % 31 == 0 else {
            throw .invalidHeaderChecksum
        }
        guard flags & 0x20 == 0 else {
            throw .presetDictionaryRequired
        }
        return window
    }
}
