# Verification record

The preview wraps CertPolySolve 0.8.0, commit `df4a908952e594baef3dc4cda2652b0aa0e0ce8d`.
The native checkout is unchanged. No package was submitted or published.

| Check | Outcome |
| --- | --- |
| BinaryBuilder 0.6.6 with the Yggdrasil project | Built and packaged `x86_64-linux-gnu-cxx11` using GCC 12.1 |
| Generated binary wrapper | `CertPolySolve_jll` 0.8.0+0, ABI 3 |
| Julia 1.10.14 | 65/65 tests passed |
| Julia 1.13.5 | 65/65 tests passed |
| Aqua 0.8.19 | Package checks passed in the development environment |
| RegistryTools rehearsal | Temporary registry accepted the two test entries. It noted the native version starts at 0.8.0+0 |
| Fresh Julia 1.13.5 depot | Installed the wrapper by name from the temporary registry and verified roots and multiplicity |
| Optional dependencies | Nemo, Polynomials, IntervalArithmetic and BinaryBuilder were absent from the clean runtime installation |

The tests cover return types, exact coefficients, roots too large or small for Float64,
repeated roots, unresolved clusters, early stops, and enclosure conversions used for
a critical-point inequality. They do not replace the upstream native test suite.

The final BinaryBuilder audit could not infer the minimum CPU instruction set due
to a CPUID instruction. The native code checks for AVX2 and FMA at runtime and has
a fallback kernel in `src/platform/kernel_variant.cpp`. Only an AVX2-capable host
was used. Other platforms and pre-AVX2 CPUs remain untested. The binary targets
64-bit Linux with glibc. Its SHA-256 is
`a7ae480f50e600a7f14528cb922a226b4f44addd95113f092a278eabe5160e34`.

The trial checks installation from a local registry with the ordinary Julia ecosystem
as its dependency source. It does not confer General registration, a name reservation,
or cross-platform build approval.
