internal import Binary
internal import Byte
internal import IETF_RFC_1951

extension IETF.RFC.`1950` {

    struct Header {

        let window: IETF.RFC.`1951`.Window
        let level: IETF.RFC.`1951`.Level
        let dictionary: UInt32?
    }
}

extension IETF.RFC.`1950`.Header {

    func write<Output: RangeReplaceableCollection>(into output: inout Output) where Output.Element == Byte {
        let method = (window.bits - 8) << 4 | 8
        let effort: UInt8 =
            switch level {
            case .none: 0
            case .fast: 1
            case .balanced: 2
            case .best: 3
            }
        let flags = effort << 6 | (dictionary == nil ? 0 : Self.dictionaryFlag)
        let value = UInt16(method) << 8 | UInt16(flags)
        output.append(Byte(method))
        output.append(Byte(flags | UInt8((31 - value % 31) % 31)))
        dictionary?.bytes(into: &output, endianness: .big)
    }

    static let dictionaryFlag: UInt8 = 0x20

    static func check(_ input: [Byte]) throws(IETF.RFC.`1950`.Error) {
        guard !input.isEmpty else {
            throw .empty
        }
        guard input.count >= 6 else {
            throw .tooShort
        }
    }

    static func read(
        _ method: UInt8,
        _ flags: UInt8
    ) throws(IETF.RFC.`1950`.Error) -> (window: IETF.RFC.`1951`.Window, hasDictionary: Bool) {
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
        return (window, flags & dictionaryFlag != 0)
    }
}
