module CertPolySolve

using CertPolySolve_jll: libcertpolysolve

export roots, realroots, roots_with_multiplicities, solve

"""An exact binary endpoint equal to `mantissa * 2^exponent`."""
struct Dyadic
    mantissa::BigInt
    exponent::BigInt
end

function Base.show(io::IO, d::Dyadic)
    print(io, d.mantissa)
    iszero(d.mantissa) || iszero(d.exponent) || print(io, " × 2^(", d.exponent, ")")
end

# Only expand a dyadic denominator on explicit conversion. A very large
# exponent is inexpensive to store but may be infeasible to materialize.
function Base.Rational{BigInt}(d::Dyadic)
    iszero(d.mantissa) && return big(0)//1
    e = Int(d.exponent)
    abs(big(e)) <= 8 * 1024^2 ||
        throw(ArgumentError("endpoint too large to expand safely as a rational"))
    e >= 0 ? (d.mantissa << e)//1 : d.mantissa//(big(1) << -e)
end

struct DyadicInterval
    lo::Dyadic
    hi::Dyadic
end

"""A closed complex rectangle with exact dyadic endpoints."""
struct Box
    real::DyadicInterval
    imag::DyadicInterval
end
Base.real(b::Box) = b.real
Base.imag(b::Box) = b.imag

"""A certified region. A count alone does not establish a multiple root."""
struct Region
    enclosure::Box
    count::Int
    multiplicity::Union{Nothing,Int}
    realness::Symbol
    certificate::String
    value::Union{Nothing,ComplexF64}
end

"""Julia-owned data, including any certified partial answer after an early stop."""
struct Solution
    degree::Int
    bits::Int
    work_bits::Int
    goal::Symbol
    real_only::Bool
    complete::Bool
    goal_met::Bool
    termination::Symbol
    stop_reason::Symbol
    diagnostics::String
    regions::Vector{Region}
end

function Base.show(io::IO, s::Solution)
    print(io, "CertPolySolve.Solution(degree=", s.degree, ", regions=", length(s.regions),
          ", goal=", s.goal, ", bits=", s.bits, ", termination=", s.termination, ")")
end

struct SolveError <: Exception
    result::Solution
end
Base.showerror(io::IO, e::SolveError) =
    print(io, "CertPolySolve stopped (", e.result.termination, "): ", e.result.diagnostics)

include("native.jl")
include("roots.jl")

end
