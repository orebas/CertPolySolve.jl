using TOML

# Resolve paths in a temporary copy. Pkg still verifies the checksum and git tree.
function local_jll(dir)
    jll = joinpath(dir, "CertPolySolve_jll")
    cp(joinpath(@__DIR__, "CertPolySolve_jll"), jll)
    manifest = joinpath(jll, "Artifacts.toml")
    artifacts = TOML.parsefile(manifest)
    for item in artifacts["CertPolySolve"], download in item["download"]
        archive = joinpath(@__DIR__, download["url"])
        isfile(archive) || error("Missing preview archive: $archive")
        download["url"] = "file://" * replace(archive, "%" => "%25", " " => "%20",
                                              "#" => "%23", "?" => "%3F")
    end
    open(io -> TOML.print(io, artifacts), manifest, "w")
    return jll
end
