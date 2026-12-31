#if Coverage || Mutation
    public import Test

    extension Test.Coverage {
        public enum Trap {}
    }

    extension Test.Coverage.Trap {
        public static let source = """
            #include <signal.h>
            #include <stdlib.h>
            #include <unistd.h>
            extern int __llvm_profile_write_file(void) __attribute__((weak));
            static const int numbers[] = {SIGILL, SIGTRAP, SIGABRT};
            static struct sigaction previous[3];
            static void written(int number) {
                if (__llvm_profile_write_file) __llvm_profile_write_file();
                for (int i = 0; i < 3; i++)
                    if (numbers[i] == number) sigaction(number, &previous[i], 0);
                raise(number);
            }
            __attribute__((constructor)) static void installed(void) {
                struct sigaction action = {.sa_handler = written};
                sigemptyset(&action.sa_mask);
                for (int i = 0; i < 3; i++) sigaction(numbers[i], &action, &previous[i]);
            }
            _Noreturn void __real__exit(int code);
            __attribute__((visibility("hidden"))) _Noreturn void __wrap__exit(int code) {
                if (__llvm_profile_write_file) __llvm_profile_write_file();
                __real__exit(code);
            }
            __attribute__((visibility("hidden"))) _Noreturn void __wrap__Exit(int code) { __wrap__exit(code); }

            """

        public static let wrapped = ["_exit", "_Exit"]
    }
#endif
