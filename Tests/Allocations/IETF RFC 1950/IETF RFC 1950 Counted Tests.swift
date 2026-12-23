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
            Self.record("IETF.RFC.`1950`.compress(_:into:level:window:)", expected: 131) {
                var output: [Byte] = []
                output.reserveCapacity(256)
                IETF.RFC.`1950`.compress(Self.text, into: &output, level: .balanced)
                Benchmark.consume(output)
            }
        }

        @Test
        func `compress(_:level:) of an array`() {
            Self.record("IETF.RFC.`1950`.compress(_:level:window:)", expected: 132) {
                Benchmark.consume(IETF.RFC.`1950`.compress(Self.text, level: .balanced))
            }
        }

        @Test
        func `decompress(_:) of a zlib stream`() {
            Self.record("IETF.RFC.`1950`.decompress(_:window:)", expected: 3) {
                do throws(IETF.RFC.`1950`.Error) {
                    Benchmark.consume(try IETF.RFC.`1950`.decompress(Self.zlib))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `decompress(_:into:) into a reserved array`() {
            Self.record("IETF.RFC.`1950`.decompress(_:into:window:)", expected: 3) {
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
    }
#endif
