# Run with julia -i packaging/try.jl. The project and the file URL are temporary.
using Pkg
using Base.BinaryPlatforms: HostPlatform, triplet
include("preview/local-jll.jl")

startswith(triplet(HostPlatform()), "x86_64-linux-gnu") ||
    error("This preview has a binary for x86_64 Linux with glibc only.")
let
    project = mktempdir()
    Pkg.activate(project)
    jll = local_jll(project)
    src = dirname(@__DIR__)
    Pkg.develop([Pkg.PackageSpec(path=jll), Pkg.PackageSpec(path=src)])
end

import CertPolySolve as CPS
@show CPS.realroots([-2, 0, 1])
@show CPS.roots_with_multiplicities([-1, 3, -3, 1])
if "--test" in ARGS
    Pkg.test("CertPolySolve")
end
