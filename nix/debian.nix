{ spec }:

{
  control = {
    Package = "llvm-${spec.llvmMajor}";
    Name = "LLVM ${spec.llvmMajor}";
    Version = spec.llvmVersion;
    Architecture = "iphoneos-arm";
    Section = "Development";
    Priority = "optional";
    Maintainer = "Polina Sireneva <aalx2176@gmail.com>";
    Description = ''
      LLVM and Clang ${spec.llvmVersion} toolchain.
      Includes clang, clang-tools-extra, libc++, libc++abi, and compiler-rt builtins.
      Installed under ${spec.installPrefix}.
    '';
  };
}
