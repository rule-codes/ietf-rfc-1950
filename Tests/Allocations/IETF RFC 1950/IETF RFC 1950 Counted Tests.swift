#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import IETF_RFC_1950
    import Testing

    extension Allocations {
        static let text: [Byte] = Array("The quick brown fox jumps over the lazy dog".utf8).map { Byte($0) }

        static let zlib: [Byte] = IETF.RFC.`1950`.compress(text)

        static let deflated: [Byte] = Array(zlib[2..<(zlib.count - 4)])

        @Test
        func `Adler32.update(_:) of an array`() {
            Self.record("IETF.RFC.`1950`.Adler32.update(_:)", expected: 0) {
                var adler = IETF.RFC.`1950`.Adler32()
                adler.update(Self.text)
                Benchmark.consume(adler)
            }
        }

        @Test
        func `Adler32.checksum(_:) of an array`() {
            Self.record("IETF.RFC.`1950`.Adler32.checksum(_:)", expected: 0) {
                Benchmark.consume(IETF.RFC.`1950`.Adler32.checksum(Self.text))
            }
        }

        @Test
        func `compress(_:into:level:) into a reserved array`() {
            Self.record("IETF.RFC.`1950`.compress(_:into:level:window:)", expected: 132) {
                var output: [Byte] = []
                output.reserveCapacity(256)
                IETF.RFC.`1950`.compress(Self.text, into: &output, level: .balanced)
                Benchmark.consume(output)
            }
        }

        @Test
        func `compress(_:level:) of an array`() {
            Self.record("IETF.RFC.`1950`.compress(_:level:window:)", expected: 133) {
                Benchmark.consume(IETF.RFC.`1950`.compress(Self.text, level: .balanced))
            }
        }

        @Test
        func `decompress(_:) of a zlib stream`() {
            Self.record("IETF.RFC.`1950`.decompress(_:window:)", expected: 4) {
                do throws(IETF.RFC.`1950`.Error) {
                    Benchmark.consume(try IETF.RFC.`1950`.decompress(Self.zlib))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `decompress(_:into:) into a reserved array`() {
            Self.record("IETF.RFC.`1950`.decompress(_:into:window:)", expected: 4) {
                var output: [Byte] = []
                output.reserveCapacity(256)
                do throws(IETF.RFC.`1950`.Error) {
                    try IETF.RFC.`1950`.decompress(Self.zlib, into: &output)
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
        }

        @Test
        func `unwrap(_:) of a zlib stream`() {
            Self.record("IETF.RFC.`1950`.unwrap(_:)", expected: 0) {
                do throws(IETF.RFC.`1950`.Error) {
                    Benchmark.consume(try IETF.RFC.`1950`.unwrap(Self.zlib))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `wrap(deflated:level:originalData:into:) into a reserved array`() {
            Self.record("IETF.RFC.`1950`.wrap(deflated:level:window:originalData:into:)", expected: 1) {
                var output: [Byte] = []
                output.reserveCapacity(256)
                IETF.RFC.`1950`.wrap(deflated: Self.deflated, level: .balanced, originalData: Self.text, into: &output)
                Benchmark.consume(output)
            }
        }

        @Test
        func `compress in pieces`() {
            Self.record("IETF.RFC.`1950`.Compressor.update(_:into:)", expected: 2) {
                var compressor = IETF.RFC.`1950`.Compressor()
                var output: [Byte] = []
                compressor.update(Self.text, into: &output)
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1950`.Compressor.flush(into:)", expected: 135) {
                var compressor = IETF.RFC.`1950`.Compressor()
                var output: [Byte] = []
                compressor.update(Self.text, into: &output)
                compressor.flush(into: &output)
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1950`.Compressor.finish(into:)", expected: 133) {
                var compressor = IETF.RFC.`1950`.Compressor()
                var output: [Byte] = []
                compressor.update(Self.text, into: &output)
                compressor.finish(into: &output)
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1950`.Compressor.init(level:window:dictionary:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`1950`.Compressor(dictionary: Self.text.dropFirst()))
            }
        }

        @Test
        func `decompress in pieces`() {
            Self.record("IETF.RFC.`1950`.Decompressor.update(_:into:)", expected: 6) {
                var decompressor = IETF.RFC.`1950`.Decompressor()
                var output: [Byte] = []
                do throws(IETF.RFC.`1950`.Error) {
                    for byte in Self.zlib { try decompressor.update(CollectionOfOne(byte), into: &output) }
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1950`.Decompressor.init(window:dictionary:)", expected: 1) {
                Benchmark.consume(IETF.RFC.`1950`.Decompressor(dictionary: Self.text.dropFirst()))
            }
        }
    }
#endif
