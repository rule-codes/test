#if Differential && Property
    public import Arbitrary
    public import Byte
    public import Cardinal
    internal import Random
    public import Test

    extension Test {
        public enum Differential {}
    }

    extension Test.Differential {
        public static func check<Reason: Swift.Error>(
            _ property: Test.Property,
            block: Cardinal,
            _ mine: ([Byte]) -> [Byte],
            against reference: ([Byte]) throws(Reason) -> [Byte]
        ) throws(Test.Property.Failure<[Byte], Difference<Reason>>) {
            try property.check(inputs(block: block)) { (input: [Byte]) throws(Difference<Reason>) in
                let expected: [Byte]
                do throws(Reason) { expected = try reference(input) } catch { throw .reference(error) }
                let actual = mine(input)
                guard actual == expected else { throw .output(mine: actual, reference: expected) }
            }
        }

        public static func inputs(
            block: Cardinal,
            blocks: Cardinal = 8,
            longest: Cardinal = 65_536
        ) -> Arbitrary<[Byte]> {
            let short = Int(clamping: block) * Int(clamping: blocks)
            let long = Int(clamping: longest)
            return Arbitrary { source throws(Arbitrary<[Byte]>.Error) in
                let limit = Int.random(in: 0..<1_000, using: &source) == 0 ? long : short
                var bytes = [UInt8](repeating: 0, count: Int.random(in: 0...limit, using: &source))
                var span = bytes.mutableSpan
                var raw = span.mutableBytes
                source.fill(&raw)
                return Arbitrary<[Byte]>.Draw(bytes.map { Byte(bitPattern: $0) }) { input in
                    input.isEmpty ? [] : [[], Array(input.prefix(input.count / 2)), Array(input.dropLast())]
                }
            }
        }
    }
#endif
