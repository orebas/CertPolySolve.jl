# CertPolySolve Julia packaging preview

## Linux and Windows

Use Julia 1.10 or later and a checkout of this repository. The preview bundles
the solver for x86-64 and ARM64 Linux with glibc and x64 Windows. Julia downloads
its ordinary package dependencies on first use. Run from the repository root

```sh
julia packaging/setup.jl
julia --project=.preview
```

For a disposable REPL with `CPS` already imported, run `julia -i packaging/try.jl`.
Use `julia packaging/try.jl --test` for the full suite including optional integrations.

## macOS

The Yggdrasil recipe targets both Apple silicon and Intel. Until prebuilt Mac
binaries are available, the preview has an experimental source build. Use a
current Xcode toolchain with C++20 support, Git and Homebrew. On an M-series Mac
use native ARM64 Julia and Homebrew. Check that `julia -e 'println(Sys.ARCH)'`
prints `aarch64`. An Intel Julia process under Rosetta reports `x86_64`.

```sh
brew install cmake gmp mpfr
julia packaging/setup.jl --build
julia --project=.preview
```

The build checks out the pinned native v0.8.0 commit, uses Homebrew for GMP
and MPFR headers, and links to Julia's GMP, MPFR and FLINT libraries. It uses
a local loader in `.preview/native/`. This path exercises the bindings. The
generated macOS JLL still needs separate testing.

## Use the project

```julia
import CertPolySolve as CPS
CPS.roots([1, 0, 1])
CPS.roots_with_multiplicities([-1, 3, -3, 1])
CPS.realroots(BigFloat, [-2, 0, 1]; bits=200)
CPS.solve([1, -2, 1]).regions
```

The default setup creates an ignored project in `.preview/`. Run scripts with
`julia --project=.preview path/to/script.jl`. To run the tests after either setup,
use `julia --project=.preview -e 'using Pkg; Pkg.test("CertPolySolve")'`.

To add both packages to an existing research project, append its directory to
the setup command, for example `julia packaging/setup.jl ../research` or
`julia packaging/setup.jl --build ../research` on macOS. This runs `Pkg.develop`
in **that project**, updating its Project and Manifest. Keep the checkout in
place. Rerun setup if you move it, change machines or update the binary.
[The API notes](../README.md) explain accuracy, extensions and limits.

## Native library and licenses

The [MIT License](../LICENSE) covers the original Julia bindings. The generated
[JLL wrapper](preview/CertPolySolve_jll/LICENSE) carries its own MIT notice.
The native CertPolySolve 0.8.0 shared library is copyright © 2026 Oren Bassik
and distributed under LGPL-3.0-or-later. The [build recipe](C/CertPolySolve/build_tarballs.jl)
pins the [corresponding source](https://github.com/orebas/certpolysolve/tree/df4a908952e594baef3dc4cda2652b0aa0e0ce8d).
Each [binary archive](preview/products/) includes the GNU GPL and LGPL texts
(`COPYING` and `COPYING.LESSER`) and third-party notices under
`share/licenses/CertPolySolve/`. Dependencies retain their own licenses.

To use a compatible build with the bundled JLL, add the following entry to
`LocalPreferences.toml` beside your active project's `Project.toml`. For the
default preview this is `.preview/LocalPreferences.toml`. Use the absolute
path to your shared library and restart Julia.

```toml
[CertPolySolve_jll]
libcertpolysolve_path = "/absolute/path/to/libcertpolysolve.so"
```

The replacement must provide C ABI 3 and work with the same FLINT, GMP and
MPFR libraries. On Windows use the path to the DLL, with forward slashes.
For the local macOS source build, the loader uses the dylib under
`.preview/native/<machine>/CertPolySolve_jll/lib/` directly.

## How the public installation would work

1. **BinaryBuilder** compiles the pinned C++ source into a shared library for each
   supported target. The [recipe](C/CertPolySolve/build_tarballs.jl) builds only
   the library. The upstream [v0.8.0 source](https://github.com/orebas/certpolysolve/tree/df4a908952e594baef3dc4cda2652b0aa0e0ce8d)
   carries the LGPL-3.0-or-later license. The binary archive includes the upstream
   license files and third-party notices.
2. **Yggdrasil** is the community repository that reviews recipes and builds
   releases. Its automation publishes the platform artifacts and registers a
   generated package named `CertPolySolve_jll`. This loads the right native library
   and its dependencies. The FLINT 3.6 dependency uses the same `~301.600.0`
   compatibility series as Nemo 0.56.1 through 0.58.x. Earlier Nemo releases
   require older FLINT builds. The loader must bring in Julia's GMP-compatible
   FLINT before the solver. An arbitrary system FLINT may require missing GMP symbols.
3. **CertPolySolve.jl** is the Julia API. Only the JLL is a direct runtime dependency.
   Optional integrations load via package extensions. The project pins native 0.8.0
   and checks ABI 3. Review both before moving to another native version.
4. **General** is the registry used by Julia's package manager. After both packages
   are accepted, users can install with `using Pkg; Pkg.add("CertPolySolve")`.
   End users on supported platforms do not need CMake, BinaryBuilder, or a compiler.

## Release checklist

- Submit only `C/CertPolySolve/build_tarballs.jl` to Yggdrasil. The preview directory
  and its local binaries are test fixtures. Review the binary audit and test each
  release target in CI. The native library assumes 64-bit FLINT limbs and threaded
  FLINT. Check the baseline CPU path on an x86 machine without AVX2.
- Wait for `CertPolySolve_jll` to appear in General. Confirm the generated UUID,
  version, and product name against the Julia wrapper. Remove the temporary
  binaries and preview scripts before registering the Julia package.
- Keep the Julia MIT license and native license notices separate. Review the
  package name, UUID and supported Julia versions.
- Run the wrapper tests on Julia 1.10 and current stable using the public JLL on
  each supported OS. Check a new user environment. Register the wrapper through
  Registrator and set up TagBot for releases.

## References

- [Yggdrasil contribution process](https://github.com/JuliaPackaging/Yggdrasil/blob/master/CONTRIBUTING.md)
- [FLINT build and version mapping](https://github.com/JuliaPackaging/Yggdrasil/blob/master/F/FLINT/build_tarballs.jl)
- [General registry rules](https://github.com/JuliaRegistries/General#registering-a-package)
- [Registry maintainers on new JLLs, February 2026](https://discourse.julialang.org/t/135754)
- [Order of registration, December 2026](https://discourse.julialang.org/t/143687)
- [Julia package extensions](https://pkgdocs.julialang.org/v1/creating-packages/#Conditional-loading-of-code-in-packages-(Extensions))

## Rebuild the preview

Use Yggdrasil's root Julia project for `preview/generate.jl` and
`preview/registry-test.jl`. Copy the solver archives and the matching
`.meta.json` files from BinaryBuilder into `preview/products/`. Leave out the
build logs. The generator discovers the available targets and updates the
preview JLL. The registry test uses Julia 1.13's compressed General index
and a temporary registry to test installation by name. Neither script publishes
a package.
