# Set up a reusable project without changing the user's global environment.
using Pkg
include("preview/local-jll.jl")

function source_jll()
    (Sys.isapple() || Sys.islinux()) && Sys.WORD_SIZE == 64 ||
        error("Local builds require 64-bit macOS or Linux")
    preview = joinpath(@__DIR__, "preview")
    dir = joinpath(dirname(@__DIR__), ".preview", "native", Sys.MACHINE, "CertPolySolve_jll")
    mkpath(joinpath(dir, "src"))
    write(joinpath(dir, "Project.toml"), read(joinpath(preview, "CertPolySolve_jll", "Project.toml")))
    write(joinpath(dir, "src", "CertPolySolve_jll.jl"), read(joinpath(preview, "native.jl")))
    script = joinpath(preview, "build.jl")
    run(`$(Base.julia_cmd()) --startup-file=no --project=$dir $script`)
    return dir
end

let
    build = "--build" in ARGS
    paths = filter(!=("--build"), ARGS)
    length(paths) <= 1 && !any(p -> startswith(p, "-"), paths) ||
        error("Usage: julia packaging/setup.jl [--build] [project-directory]")
    root = dirname(@__DIR__)
    project = isempty(paths) ? joinpath(root, ".preview") : abspath(only(paths))
    isdir(project) && realpath(project) == realpath(root) &&
        error("Choose a separate Julia project for the preview")
    jll = build ? source_jll() : bundled_jll()
    Pkg.activate(project)
    Pkg.develop([Pkg.PackageSpec(path=jll), Pkg.PackageSpec(path=root)])
end

import CertPolySolve as CPS
@assert CPS.roots_with_multiplicities([-1, 3, -3, 1]) == [(1, 3)]
println("CertPolySolve ready on Julia ", VERSION, " (", Sys.MACHINE, ")")
println("Project: ", Base.active_project())
