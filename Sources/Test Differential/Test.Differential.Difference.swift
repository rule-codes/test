#if Differential && Property
    public import Byte
    public import Test

    extension Test.Differential {
        public enum Difference<Reason: Swift.Error>: Swift.Error {
            case output(mine: [Byte], reference: [Byte])
            case reference(Reason)
        }
    }
#endif
