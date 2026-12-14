# Maintainer tool. Use Yggdrasil's Julia project, with the local builds under products/.
using BinaryBuilder, Pkg
empty!(ARGS)
push!(ARGS, "--meta-json")
include(joinpath(@__DIR__, "../C/CertPolySolve/build_tarballs.jl"))
dir = joinpath(@__DIR__, "products")
archives = filter(f -> endswith(f, ".tar.gz"), readdir(dir))
available = filter(p -> "$name.v$version.$(triplet(p)).tar.gz" in archives, platforms)
length(available) == length(archives) > 0 || error("Missing or unexpected product archive")
BinaryBuilder.rebuild_jll_package(name, v"0.8.0+0", sources, available, products,
    dependencies, dir, "products";
    code_dir=joinpath(@__DIR__, "CertPolySolve_jll"), julia_compat="1.10",
    verbose=true, from_scratch=false)
