# Local source build only. BinaryBuilder generates the distributed JLL.
module CertPolySolve_jll
using FLINT_jll, GMP_jll, MPFR_jll, Libdl
const libcertpolysolve = joinpath(@__DIR__, "..", "lib", "libcertpolysolve." * Libdl.dlext)
function __init__()
    Libdl.dlopen(libcertpolysolve)
end
end
