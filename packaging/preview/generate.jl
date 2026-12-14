# Maintainer tool. Use Yggdrasil's Julia project, with the local product under products/.
using BinaryBuilder, Pkg
empty!(ARGS)
push!(ARGS, "--meta-json")
include(joinpath(@__DIR__, "../C/CertPolySolve/build_tarballs.jl"))
dir = joinpath(@__DIR__, "products")
linux = only(filter(p -> triplet(p) == "x86_64-linux-gnu-cxx11", platforms))
BinaryBuilder.rebuild_jll_package(name, v"0.8.0+0", sources, [linux], products,
    dependencies, dir, "products";
    code_dir=joinpath(@__DIR__, "CertPolySolve_jll"), julia_compat="1.10",
    verbose=true, from_scratch=false)
