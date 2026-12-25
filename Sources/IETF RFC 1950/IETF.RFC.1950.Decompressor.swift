internal import Binary
public import Byte
public import Cardinal
public import IETF_RFC_1951

extension IETF.RFC.`1950` {

    public struct Decompressor: Sendable {

        private var step = Step.header
        private var held: [Byte] = []
        private var checksum = Adler32()
        private let window: IETF.RFC.`1951`.Window
        private let dictionary: [Byte]?

        public init(window: IETF.RFC.`1951`.Window = .largest) {
            self.window = window
            dictionary = nil
        }

        public init<Bytes>(window: IETF.RFC.`1951`.Window = .largest, dictionary: Bytes)
        where Bytes: Swift::Collection, Bytes.Element == Byte {
            self.window = window
            self.dictionary = Array(dictionary)
        }
    }
}

extension IETF.RFC.`1950`.Decompressor {

    private enum Step {

        case header

        case dictionary(IETF.RFC.`1951`.Window)

        case data(IETF.RFC.`1951`.Decompressor)

        case checksum

        case ended

        case failed(IETF.RFC.`1950`.Error)
    }

    public var isFinished: Bool {
        status == .finished
    }

    public var status: IETF.RFC.`1951`.Decompressor.Status {
        switch step {
        case .ended: .finished
        case .data(let inflate): inflate.status == .outputWaiting ? .outputWaiting : .needsInput
        case .header, .dictionary, .checksum, .failed: .needsInput
        }
    }

    @discardableResult
    public mutating func update<Input, Output>(
        _ input: Input,
        into output: inout Output
    ) throws(IETF.RFC.`1950`.Error) -> Input.Index
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        try update(input, into: &output, maximum: .max)
    }

    @discardableResult
    public mutating func update<Input, Output>(
        _ input: Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1950`.Error) -> Input.Index
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        var rest = input[input.startIndex...]
        do throws(IETF.RFC.`1950`.Error) {
            while try advance(&rest, into: &output, maximum: maximum) {}
        } catch {
            step = .failed(error)
            throw error
        }
        return rest.startIndex
    }

    public func finish() throws(IETF.RFC.`1950`.Error) {
        switch step {
        case .ended: return
        case .failed(let error): throw error
        case .data: throw .deflateError(.unexpectedEndOfInput)
        case .header, .dictionary, .checksum: throw .tooShort
        }
    }

    private mutating func advance<Input, Output>(
        _ rest: inout Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1950`.Error) -> Bool
    where
        Input: Swift::Collection,
        Input.SubSequence == Input,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        switch step {
        case .header:
            guard let bytes = take(2, from: &rest) else { return false }
            let (stated, hasDictionary) = try IETF.RFC.`1950`.Header.read(bytes[0].underlying, bytes[1].underlying)
            guard stated <= window else { throw .windowTooLarge(stated) }
            step = hasDictionary ? .dictionary(stated) : .data(IETF.RFC.`1951`.Decompressor(window: stated))

        case .dictionary(let stated):
            guard let dictionary else { throw .presetDictionaryRequired }
            guard let expected = takeChecksum(from: &rest) else { return false }
            let actual = IETF.RFC.`1950`.Adler32.checksum(dictionary)
            guard expected == actual else { throw .dictionaryMismatch(expected: expected, actual: actual) }
            step = .data(IETF.RFC.`1951`.Decompressor(window: stated, dictionary: dictionary))

        case .data(var inflate):
            step = .checksum
            try read(&inflate, from: &rest, into: &output, maximum: maximum)
            guard inflate.isFinished else {
                step = .data(inflate)
                return false
            }

        case .checksum:
            guard let expected = takeChecksum(from: &rest) else { return false }
            guard expected == checksum.value else {
                throw .checksumMismatch(expected: expected, actual: checksum.value)
            }
            step = .ended

        case .ended:
            return false

        case .failed(let error):
            throw error
        }
        return true
    }

    private mutating func read<Input, Output>(
        _ inflate: inout IETF.RFC.`1951`.Decompressor,
        from rest: inout Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1950`.Error)
    where
        Input: Swift::Collection,
        Input.SubSequence == Input,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        let known = output.count
        do throws(IETF.RFC.`1951`.Error) {
            rest = rest[try inflate.update(rest, into: &output, maximum: maximum)...]
        } catch {
            throw .deflateError(error)
        }
        checksum.update(output[output.index(output.startIndex, offsetBy: known)...])
    }

    private mutating func takeChecksum<Input>(from rest: inout Input) -> UInt32?
    where Input: Swift::Collection, Input.SubSequence == Input, Input.Element == Byte {
        take(4, from: &rest).flatMap { UInt32(bytes: $0, endianness: .big) }
    }

    private mutating func take<Input>(_ count: Int, from rest: inout Input) -> [Byte]?
    where Input: Swift::Collection, Input.SubSequence == Input, Input.Element == Byte {
        let piece = rest.prefix(count - held.count)
        held.append(contentsOf: piece)
        rest = rest[piece.endIndex...]
        guard held.count == count else { return nil }
        defer { held = [] }
        return held
    }
}
