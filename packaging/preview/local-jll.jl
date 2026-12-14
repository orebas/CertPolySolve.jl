using Pkg, TOML
using Base.BinaryPlatforms: HostPlatform, triplet

function archive_url(relative)
    archive = joinpath(@__DIR__, relative)
    isfile(archive) || error("Missing preview archive: $archive")
    path = Sys.iswindows() ? "/" * replace(archive, '\\' => '/') : archive
    return "file://" * replace(path, "%" => "%25", " " => "%20", "#" => "%23", "?" => "%3F")
end

# Populate Pkg's artifact cache from the local archive. Pkg checks both hashes.
function bundled_jll()
    jll = joinpath(@__DIR__, "CertPolySolve_jll")
    meta = Pkg.Artifacts.artifact_meta("CertPolySolve", joinpath(jll, "Artifacts.toml"))
    if isnothing(meta)
        hint = Sys.isapple() ? " See packaging/README.md for the macOS --build option." : ""
        error("No preview binary for $(triplet(HostPlatform())).$hint")
    end
    download = only(meta["download"])
    result = Pkg.Artifacts.download_artifact(Base.SHA1(meta["git-tree-sha1"]),
        archive_url(download["url"]), download["sha256"])
    result === true || throw(result)
    return jll
end

# The registry rehearsal needs a standalone copy with absolute download URLs.
function local_jll(dir)
    jll = joinpath(dir, "CertPolySolve_jll")
    cp(joinpath(@__DIR__, "CertPolySolve_jll"), jll)
    manifest = joinpath(jll, "Artifacts.toml")
    artifacts = TOML.parsefile(manifest)
    for item in artifacts["CertPolySolve"], download in item["download"]
        download["url"] = archive_url(download["url"])
    end
    open(io -> TOML.print(io, artifacts), manifest, "w")
    return jll
end
