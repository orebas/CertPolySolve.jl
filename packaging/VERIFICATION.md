# Verification record

The preview wraps CertPolySolve 0.8.0, commit `df4a908952e594baef3dc4cda2652b0aa0e0ce8d`.
BinaryBuilder 0.6.6 generated `CertPolySolve_jll` 0.8.0+0 for ABI 3.
The native checkout is unchanged.

| Target | What passed |
| --- | --- |
| Linux x86-64, glibc | All 65 tests with Julia 1.10.14 and 1.13.5 using the bundled JLL |
| Linux x86-64, local CMake build | All 65 tests with Julia 1.13.5 using the source fallback |
| Linux x86-64, QEMU Nehalem | Julia 1.13.5 smoke test with AVX2 and FMA unavailable |
| Linux ARM64, glibc, QEMU | Julia 1.13.5 loaded the generated JLL and passed the smoke test |
| Windows x64, Wine | Julia 1.13.5 loaded the generated JLL, passed setup with cached artifacts and passed the smoke test in a new process |
| Apple silicon and Intel macOS | Both targets appear in the recipe. Builds and Julia tests are pending |

The smoke test checks the real roots of x² − 2, complex roots of x² + 1, the
triple root of (x − 1)³ and a certified solve with rational input. Emulation is
a preliminary check. Native runners are still needed. BinaryBuilder could not
infer the x86 minimum CPU instruction set because the solver uses CPUID for
runtime dispatch in `src/platform/kernel_variant.cpp`.

On Windows the FLINT import library named a versioned DLL. The recipe now
links against the name loaded by FLINT_jll. Fresh extraction under Wine
reported a tree hash mismatch matching the hash obtained by setting all file
modes to executable. The Windows test used artifacts verified on Linux.
A fresh install on native Windows remains unverified.

## Packaging checks

- Julia's package manager checked all three archive SHA-256 values and
  extracted Git tree hashes in a fresh Linux depot. The expected values are
  in [Artifacts.toml](preview/CertPolySolve_jll/Artifacts.toml).
- On Linux, setup succeeded twice in the same project. A second checkout in
  a path containing spaces, `%` and `#` also worked with a clean artifact cache.
- RegistryTools accepted both entries in a disposable registry and flagged
  the JLL's first version as 0.8.0+0. In a fresh Julia 1.13.5 depot the package
  installed by name and returned the expected roots and multiplicity.
  Nemo, Polynomials, IntervalArithmetic and BinaryBuilder were absent.
- Aqua 0.8.19 passed in the original development environment.

The local registration rehearsal does not publish anything to General.
