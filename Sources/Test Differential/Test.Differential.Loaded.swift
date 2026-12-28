#if Differential && Property
    #if os(Linux)
        internal import POSIX_Loader
        internal import Test

        extension Test.Differential {
            @safe struct Loaded {
                private let handle: Loader.Library.Handle
            }
        }

        extension Test.Differential.Loaded {
            init(_ library: Swift.String) throws(Test.Differential.Libcrypto.Error) {
                let opened: Loader.Library.Handle? = library.withCString { name in
                    do throws(Loader.Error) {
                        return unsafe Optional(try unsafe POSIX.Loader.Library.open(path: name))
                    } catch {
                        return nil
                    }
                }
                guard let opened = unsafe opened else { throw .missing }
                unsafe self.handle = unsafe opened
            }

            @unsafe func function<Function>(
                _ name: Swift.String,
                as type: Function.Type
            ) throws(Test.Differential.Libcrypto.Error) -> Function {
                let found: UnsafeRawPointer? = name.withCString { pointer in
                    do throws(Loader.Error) {
                        return try unsafe ISO.`9945`.Loader.Symbol.lookup(name: pointer, handle: handle.address)
                    } catch {
                        return nil
                    }
                }
                guard let found = unsafe found else { throw .symbol(name) }
                // SAFETY: the address of a C function, taken as the function type the caller states for it.
                return unsafe unsafeBitCast(found, to: type)
            }
        }
    #endif
#endif
