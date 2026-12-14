# Source fallback for developers until the public JLL is available.
# Run in a separate process so build dependencies stay out of the user's project.
using Pkg
Pkg.instantiate()
using FLINT_jll, GMP_jll, MPFR_jll

function build_library(prefix)
    flags = String[]
    if Sys.isapple()
        arch = Sys.ARCH == :aarch64 ? "arm64" : "x86_64"
        push!(flags, "-DCMAKE_OSX_ARCHITECTURES=$arch")
        for dep in ("gmp", "mpfr")
            headers = joinpath(readchomp(`brew --prefix $dep`), "include")
            push!(flags, "-D$(uppercase(dep))_INCLUDE_DIR=$headers")
        end
    end
    mktempdir() do temp
        src, build = joinpath(temp, "src"), joinpath(temp, "build")
        run(`git -c advice.detachedHead=false clone --quiet --depth=1 --branch v0.8.0
             https://github.com/orebas/certpolysolve.git $src`)
        readchomp(`git -C $src rev-parse HEAD`) == "df4a908952e594baef3dc4cda2652b0aa0e0ce8d" ||
            error("Unexpected CertPolySolve v0.8.0 commit")
        # Link the libraries Julia loads, even when using Homebrew headers.
        run(`cmake -S $src -B $build -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF
             -DFLINT_ROOT=$(FLINT_jll.artifact_dir) -DFLINT_LIBRARY=$(FLINT_jll.libflint_path)
             -DGMP_LIBRARY=$(GMP_jll.libgmp_path) -DMPFR_LIBRARY=$(MPFR_jll.libmpfr_path)
             -DCMAKE_INSTALL_PREFIX=$prefix -DCMAKE_INSTALL_LIBDIR=lib $flags`)
        run(`cmake --build $build --target certpolysolve --parallel $(min(Sys.CPU_THREADS, 4))`)
        run(`cmake --install $build`)
    end
end

build_library(dirname(Base.active_project()))
