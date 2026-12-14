# Local, disposable registration rehearsal. Run with Yggdrasil's Julia project.
# The public registry is only read. The two snapshots and registry live in /tmp.
using RegistryTools, TOML, UUIDs
import RegistryTools as RT
include("local-jll.jl")

function register_snapshot(source, dir, registry, general)
    pkg = RT.Project(joinpath(source, "Project.toml"))
    snapshot = joinpath(dir, pkg.name)
    mkdir(snapshot)
    for entry in readdir(source)
        entry in (".git", ".preview", "Manifest.toml") && continue
        cp(joinpath(source,entry), joinpath(snapshot,entry))
    end
    git = `git -C $snapshot -c user.name=Trial -c user.email=trial@example.invalid`
    run(`$git init -q`)
    run(`$git add .`)
    run(`$git commit --no-gpg-sign -qm snapshot`)
    tree = readchomp(`$git rev-parse "HEAD^{tree}"`)
    status = RT.ReturnStatus(RT.registrator_errors)
    RT.check_and_update_registry_files(pkg, "file://" * snapshot, tree,
                                       registry, [general], status)
    println(pkg.name, "  ", status.triggered_checks)
    RT.haserror(status) && error("registry validation failed")
end

mktempdir() do dir
    # RegistryTools uses only Registry.toml to validate the external dependencies.
    general = mkdir(joinpath(dir, "index"))
    registry = mkpath(joinpath(dir, "depot", "registries", "Trial"))
    g = joinpath(first(DEPOT_PATH), "registries")
    archive = joinpath(g, TOML.parsefile(joinpath(g,"General.toml"))["path"])
    run(`tar --zstd -xf $archive -C $general Registry.toml`)
    for path in (archive, joinpath(g, "General.toml"))
        cp(path, joinpath(dirname(registry), basename(path)))
    end
    open(joinpath(registry,"Registry.toml"),"w") do io
        TOML.print(io, Dict("name"=>"Trial", "uuid"=>string(uuid4()),
                            "packages"=>Dict{String,Any}()))
    end
    jll = local_jll(mkdir(joinpath(dir, "preview")))
    register_snapshot(jll, dir, registry, general)
    register_snapshot(dirname(dirname(@__DIR__)), dir, registry, general)
    code = """
        using Pkg
        Pkg.add("CertPolySolve")
        deps = values(Pkg.dependencies())
        @assert all(p -> !(p.name in ("Nemo","IntervalArithmetic","Polynomials","BinaryBuilder")), deps)
        @assert !any(p -> p.is_tracking_path, deps)
        using CertPolySolve
        @assert roots_with_multiplicities([1,-2,1]) == [(1,2)]
        @show pathof(CertPolySolve) realroots([-2,0,1])
        println("Clean install passed")
    """
    command = `$(Base.julia_cmd()) --startup-file=no --project=$(joinpath(dir,"empty")) -e $code`
    run(addenv(command, "JULIA_DEPOT_PATH"=>joinpath(dir,"depot")*":",
               "JULIA_PKG_PRECOMPILE_AUTO"=>"0"))
end
