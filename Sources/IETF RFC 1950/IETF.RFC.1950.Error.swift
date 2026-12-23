public import Byte

extension IETF.RFC.`1950` {

    @frozen public enum Error: Swift::Error, Equatable {

        case empty

        case tooShort

        case invalidCompressionMethod(_ value: Byte)

        case invalidWindowSize(_ cinfo: Byte)

        case invalidHeaderChecksum

        case presetDictionaryRequired

        case dictionaryMismatch(expected: UInt32, actual: UInt32)

        case checksumMismatch(expected: UInt32, actual: UInt32)

        case windowTooLarge(_ window: IETF.RFC.`1951`.Window)

        case trailingBytes

        case deflateError(IETF.RFC.`1951`.Error)
    }
}

extension IETF.RFC.`1950`.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .empty:
            return "Input data is empty"

        case .tooShort:
            return "Input data too short for ZLIB format (minimum 6 bytes)"

        case .invalidCompressionMethod(let value):
            return "Invalid compression method: \(value) (expected 8 for DEFLATE)"

        case .invalidWindowSize(let cinfo):
            return "Invalid window size: CINFO=\(cinfo) (maximum is 7)"

        case .invalidHeaderChecksum:
            return "Invalid ZLIB header checksum (FCHECK)"

        case .presetDictionaryRequired:
            return "ZLIB stream requires a preset dictionary, and none was given"

        case .dictionaryMismatch(let expected, let actual):
            return
                "Preset dictionary mismatch: expected Adler-32 0x\(String(expected, radix: 16)), got 0x\(String(actual, radix: 16))"

        case .checksumMismatch(let expected, let actual):
            return
                "Adler-32 checksum mismatch: expected 0x\(String(expected, radix: 16)), got 0x\(String(actual, radix: 16))"

        case .windowTooLarge(let window):
            return "Window size of 2 to the power \(window.bits) bytes is larger than accepted"

        case .trailingBytes:
            return "Input data goes on after the Adler-32 checksum"

        case .deflateError(let error):
            return "DEFLATE error: \(error)"
        }
    }
}

extension IETF.RFC.`1950`.Error: Swift.Hashable {}
