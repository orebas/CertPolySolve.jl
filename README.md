# CertPolySolve.jl

Find roots of univariate polynomials, with certified multiplicities and optional
exact enclosures. This Julia package wraps [CertPolySolve 0.8.0](https://github.com/orebas/certpolysolve/tree/v0.8.0).

## Try the preview

Use Julia 1.10 or newer. The preview includes binaries for **Linux x86-64 and
ARM64 with glibc** and **Windows x64**. From the checkout, run

```sh
julia packaging/setup.jl
julia --project=.preview
```

On **Apple silicon or Intel macOS**, use the [local source build](packaging/README.md#macos)
for the first command. Apple silicon needs the ARM64 Julia download for a native build.

The setup checks a triple root and leaves a reusable project in `.preview/`.
Use `julia --project=.preview my_script.jl` in later sessions. For a one-off
REPL on a platform with a bundled binary, run `julia -i packaging/try.jl`.
Neither package is registered in General yet.

## First solve

```julia
import CertPolySolve as CPS
a = [-2, 0, 1]                    # constant first, x² − 2
CPS.roots(a)                      # two ComplexF64 approximations
CPS.realroots(a)                  # two Float64 approximations
CPS.roots_with_multiplicities([-1, 3, -3, 1])  # [(1 + 0im, 3)]
CPS.roots(BigFloat, a; bits=200)  # choose the component type explicitly
```

`roots` repeats a root according to its proven multiplicity. `roots_with_multiplicities`
reports one pair per distinct root. Both represent roots numerically, so two distinct
roots can round to the same number. Never infer multiplicity by grouping rounded values.

## Compare root solvers

Run [the Wilkinson example](examples/wilkinson.jl) in a temporary Julia project
from the repository root. It downloads the comparison packages on first use.

```sh
julia examples/wilkinson.jl --preview
```

The script expands `(x - 1) ⋯ (x - n)` in `BigInt` for degrees 10, 15 and 20.
It rounds the coefficients once to `Float64`. At degree 20, even an ideal solver
will see a root move by about 0.000619. The two error columns separate these effects.

- `max |z-ref|` compares the returned roots to 512-bit bisection on the supplied
  polynomial. Only bisection gets a bracket around each integer.
- `max |z-k|` compares them to the original integers. The final control row uses
  the exact input, so both columns use those integers as the reference.

Roots are paired by increasing real part. Errors include the imaginary component.
Times are medians of 11 calls after warm-up, including input and output conversions
inside each call. Solvers differ in precision and guarantees. The BigFloat rows
still start with the rounded coefficients.

## Exact inputs and certified results

Coefficients can be integers, rational numbers, finite Julia binary floats, or complex
numbers with those components. The solver uses their stored values. `0.1` and `1//10`
denote different coefficients. If Julia already promoted a mixed array to floating point,
the original fractions are lost.

```julia
q = 1 - 1//big(2)^120
s = CPS.solve([q, -2, 1]; bits=128)
@assert s.complete && s.goal_met
CPS.roots(Float64, s)  # two entries both round to 1
CPS.roots(s)           # resolves 1 ± 2^(-60) using BigFloat
for r in s.regions
    @show r.multiplicity r.count r.enclosure r.certificate
end
```

The default accuracy is 53 bits or the largest stored BigFloat precision in the
input, whichever is greater. Above 53 bits, inferred output uses BigFloat. An
explicit type uses its usual precision unless you supply `bits`. Specifying
`Float64` with `bits=200` requests tight boxes and rounds their centers to doubles.
Certificates apply to the exact boxes. A center need not be the correctly rounded root.

`solve` returns a Julia-owned snapshot with exact dyadic endpoints. Each endpoint
represents `mantissa * 2^exponent`. A region has a proven `count`, a
`multiplicity` that may be `nothing`, and a `certificate` string naming the method.
Its `value` field is the optional native ComplexF64 approximation. Use `roots(s)`
for precision-aware extraction. The method label alone cannot replay the proof.

## Stopping and accuracy

```julia
s = CPS.solve(a; bits=128, method=:auto, time_limit=2, max_work_bits=4096)
if !s.goal_met
    @show s.termination s.stop_reason s.complete s.diagnostics
end
CPS.solve(a; goal=:isolation)               # separate roots, no width requirement
CPS.solve(a; goal=:clusters, radius=1//100) # permit counted clusters
CPS.solve(a; real_only=true)                # certify the real roots
```

The default goal is `:accuracy`. `:approximation` can also accept counted clusters.
A complete cover may still fall short of the requested goal. Numeric extraction
throws on incomplete goals, isolation-only answers or unresolved multiplicities.
A `CPS.SolveError` retains the solution in `err.result`. The zero polynomial has
no finite root list. A nonzero constant has an empty list.

## Optional packages

Install only those you use. Julia loads the extensions when both packages are present.

```julia
import Polynomials, Nemo, IntervalArithmetic as IA
CPS.roots(Polynomials.Polynomial(a))
R, x = Nemo.polynomial_ring(Nemo.QQ, "x")
s = CPS.solve((x^2 - 2)^3; bits=128)
b = first(s.regions).enclosure
IA.interval(BigFloat, b)
Nemo.AcbField(192)(b)
```

The Nemo extension accepts univariate ZZ and QQ polynomials. Converted enclosures
can widen or overlap. Keep the original result for separation and multiplicities.
The preview limits expansion to rational endpoints and midpoint shifts to 8,388,608
bits. The dyadics remain accessible even if a conversion exceeds this guard.

## Development

The [packaging notes](packaging/README.md) cover the BinaryBuilder recipe, the
temporary `CertPolySolve_jll` and the steps to registration. No environment
variable or system FLINT installation is required. This preview covers coefficient inputs.
SciML solver dispatch, automatic differentiation, and formal proof export remain open.

## Licensing

The Julia bindings are copyright © 2026 Oren Bassik and distributed under the
[MIT License](LICENSE).

The bindings dynamically load the native CertPolySolve library, which is
licensed under [LGPL-3.0-or-later](https://github.com/orebas/certpolysolve/blob/v0.8.0/COPYING.LESSER).
The preview includes native binaries. See the [packaging notes](packaging/README.md#native-library-and-licenses)
for their source, build recipe, license notices and instructions for using
a replacement library.
