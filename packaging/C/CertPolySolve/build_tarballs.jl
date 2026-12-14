using BinaryBuilder, Pkg

name = "CertPolySolve"
version = v"0.8.0"

sources = [
    GitSource("https://github.com/orebas/certpolysolve.git",
              "df4a908952e594baef3dc4cda2652b0aa0e0ce8d"; tag="v$(version)"),
]

script = raw"""
cd ${WORKSPACE}/srcdir/certpolysolve
cmake -S . -B build -DCMAKE_TOOLCHAIN_FILE="${CMAKE_TARGET_TOOLCHAIN}" \
    -DCMAKE_INSTALL_PREFIX="${prefix}" -DCMAKE_BUILD_TYPE=Release \
    -DFLINT_ROOT="${prefix}" -DBUILD_TESTING=OFF
cmake --build build --target certpolysolve --parallel ${nproc}
cmake --install build
install_license COPYING COPYING.LESSER licenses/*.txt
"""

# The certified binomial bounds require 64-bit FLINT limbs.
platforms = filter(p -> nbits(p) == 64, supported_platforms())
platforms = expand_cxxstring_abis(platforms)
products = [LibraryProduct("libcertpolysolve", :libcertpolysolve)]
dependencies = [
    # FLINT maps 3.6.x to 301.600.x. Coordinate this range with Nemo.
    Dependency("FLINT_jll"; compat="~301.600.0"),
    Dependency("GMP_jll"; compat="6.2.1"),
    Dependency("MPFR_jll"; compat="4.1.1"),
]

# C++20 coroutines, std::span and <bit>. The exported library uses a C ABI.
build_tarballs(ARGS, name, version, sources, script, platforms, products, dependencies;
               preferred_gcc_version=v"12", julia_compat="1.10")
