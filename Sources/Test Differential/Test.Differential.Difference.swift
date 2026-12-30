#if Differential && Property
    public import Byte
    public import Test

    extension Test.Differential {
        public enum Difference<Reason: Swift.Error>: Swift.Error {
            case output(mine: [Byte], reference: [Byte])
            case reference(Reason)
        }
    }

    extension Test.Differential.Difference: Swift.Equatable where Reason: Swift.Equatable {}
    extension Test.Differential.Difference: Swift.Hashable where Reason: Swift.Hashable {}
#endif
