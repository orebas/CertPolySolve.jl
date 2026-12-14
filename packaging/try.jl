# Run with julia -i packaging/try.jl for a disposable Julia project.
include("preview/local-jll.jl")

let
    jll = bundled_jll()
    Pkg.activate(; temp=true)
    Pkg.develop([Pkg.PackageSpec(path=jll), Pkg.PackageSpec(path=dirname(@__DIR__))])
end

import CertPolySolve as CPS
@show CPS.realroots([-2, 0, 1])
@show CPS.roots_with_multiplicities([-1, 3, -3, 1])
if "--test" in ARGS
    Pkg.test("CertPolySolve")
end
