# CertPolySolve 0.8.0, C ABI 3. Only this file uses borrowed native pointers.
struct DyadicView
    mantissa::Cstring
    exponent::Cstring
end
struct RootView
    real_lo::DyadicView
    real_hi::DyadicView
    imag_lo::DyadicView
    imag_hi::DyadicView
    count::UInt64
    multiplicity::UInt64
    realness::Cint
    certificate::Cstring
end

const METHODS = (:auto, :classical, :secular, :piecewise)
const GOALS = (:accuracy, :clusters, :approximation, :isolation)
const TERMINATIONS = (:success, :precision_limit, :cancelled, :zero_polynomial,
                      :indeterminate_degree, :unsupported_query, :work_limit)
const STOPS = (:none, :work_budget, :cell_budget, :precision, :input, :time_limit,
               :cancelled, :iteration_budget)

function __init__()
    abi = @ccall libcertpolysolve.cps_abi_version()::UInt32
    abi == 3 || error("CertPolySolve requires ABI 3, found $abi")
end

function check(status)
    iszero(status) && return
    msg = unsafe_string(@ccall libcertpolysolve.cps_last_error()::Cstring)
    status == 1 && throw(ArgumentError(msg))
    status == 2 && throw(OutOfMemoryError())
    status == 4 && throw(OverflowError(msg))
    error("CertPolySolve error $status: $msg")
end

function enumindex(values, name)
    i = findfirst(==(name), values)
    isnothing(i) && throw(ArgumentError("expected one of $values, got $name"))
    return i - 1
end

# Use exact values throughout, including binary floats with more than 53 bits.
literal(x::Integer) = string(big(x))
function literal(x::Rational)
    isfinite(x) || throw(ArgumentError("nonfinite coefficient"))
    string(numerator(x), "/", denominator(x))
end
const MachineFloat = Union{Float16,Float32,Float64}
function literal(x::Union{MachineFloat,BigFloat})
    isfinite(x) || throw(ArgumentError("nonfinite coefficient"))
    m, e, sign = Base.decompose(x)
    string(sign * big(m), "@", e)
end
literal(x) = throw(ArgumentError("unsupported coefficient type $(typeof(x))"))

function setcoeff(p, i, z)
    a, b = literal(real(z)), literal(imag(z))
    check(@ccall libcertpolysolve.cps_polynomial_set_coefficient(
        p::Ptr{Cvoid}, i::UInt64, a::Cstring, b::Cstring)::Cint)
end
function setcoeff(p, i, z::Union{MachineFloat,Complex{<:MachineFloat}})
    isfinite(z) || throw(ArgumentError("nonfinite coefficient"))
    check(@ccall libcertpolysolve.cps_polynomial_set_coefficient_d(
        p::Ptr{Cvoid}, i::UInt64, real(z)::Cdouble, imag(z)::Cdouble)::Cint)
end

function configure(o, bits, goal, real_only, method, radius, max_work_bits, workers, time_limit)
    bits > 0 || throw(ArgumentError("bits must be positive"))
    workers > 0 || throw(ArgumentError("workers must be positive"))
    max_work_bits >= 32 || throw(ArgumentError("max_work_bits must be at least 32"))
    check(@ccall libcertpolysolve.cps_options_set_precision(o::Ptr{Cvoid}, bits::UInt64)::Cint)
    check(@ccall libcertpolysolve.cps_options_set_max_work_bits(o::Ptr{Cvoid}, max_work_bits::UInt64)::Cint)
    check(@ccall libcertpolysolve.cps_options_set_workers(o::Ptr{Cvoid}, workers::UInt32)::Cint)
    check(@ccall libcertpolysolve.cps_options_set_time_limit(o::Ptr{Cvoid}, time_limit::Cdouble)::Cint)
    check(@ccall libcertpolysolve.cps_options_set_real_only(o::Ptr{Cvoid}, real_only::Cint)::Cint)
    check(@ccall libcertpolysolve.cps_options_set_method(o::Ptr{Cvoid}, enumindex(METHODS, method)::Cint)::Cint)
    if goal === :clusters
        isnothing(radius) && throw(ArgumentError("goal=:clusters requires radius"))
        check(@ccall libcertpolysolve.cps_options_set_cluster_radius(
            o::Ptr{Cvoid}, literal(radius)::Cstring)::Cint)
    else
        isnothing(radius) || throw(ArgumentError("radius requires goal=:clusters"))
        check(@ccall libcertpolysolve.cps_options_set_goal(o::Ptr{Cvoid}, enumindex(GOALS, goal)::Cint)::Cint)
    end
end

copyendpoint(d) = Dyadic(parse(BigInt, unsafe_string(d.mantissa)),
                         parse(BigInt, unsafe_string(d.exponent)))
copyinterval(a, b) = DyadicInterval(copyendpoint(a), copyendpoint(b))

function copyregion(r, i, allow_approximation)
    view = Ref{RootView}()
    check(@ccall libcertpolysolve.cps_result_get_root(
        r::Ptr{Cvoid}, i::Csize_t, view::Ref{RootView})::Cint)
    v = view[]
    box = Box(copyinterval(v.real_lo, v.real_hi), copyinterval(v.imag_lo, v.imag_hi))
    mult = iszero(v.multiplicity) ? nothing : Int(v.multiplicity)
    value = nothing
    if allow_approximation && !isnothing(mult)
        re, im = Ref{Cdouble}(), Ref{Cdouble}()
        status = @ccall libcertpolysolve.cps_result_get_approximation(
            r::Ptr{Cvoid}, i::Csize_t, re::Ref{Cdouble}, im::Ref{Cdouble})::Cint
        # A valid region can lie outside the Float64 range.
        status in (4, 5) || check(status)
        iszero(status) && (value = complex(re[], im[]))
    end
    Region(box, Int(v.count), mult, (:unknown, :real, :nonreal)[v.realness+1],
           unsafe_string(v.certificate), value)
end

function copyresult(r, bits, goal, real_only)
    degree = @ccall libcertpolysolve.cps_result_degree(r::Ptr{Cvoid})::Int64
    work = @ccall libcertpolysolve.cps_result_work_bits(r::Ptr{Cvoid})::UInt64
    complete = @ccall libcertpolysolve.cps_result_complete(r::Ptr{Cvoid})::Cint
    ok = @ccall libcertpolysolve.cps_result_goal_met(r::Ptr{Cvoid})::Cint
    code = @ccall libcertpolysolve.cps_result_termination(r::Ptr{Cvoid})::Cint
    stop = @ccall libcertpolysolve.cps_result_stop_reason(r::Ptr{Cvoid})::Cint
    text = unsafe_string(@ccall libcertpolysolve.cps_result_diagnostics(r::Ptr{Cvoid})::Cstring)
    n = @ccall libcertpolysolve.cps_result_size(r::Ptr{Cvoid})::Csize_t
    regions = Region[copyregion(r, i, ok == 1 && goal !== :isolation) for i in 0:Int(n)-1]
    Solution(degree, bits, work, goal, real_only, Bool(complete), Bool(ok),
             TERMINATIONS[code+1], STOPS[stop+1], text, regions)
end

function native_solve(coeffs, bits, goal, real_only, method, radius, max_work_bits, workers, time_limit)
    p, o, r = ntuple(_ -> Ref{Ptr{Cvoid}}(C_NULL), 3)
    try
        check(@ccall libcertpolysolve.cps_polynomial_create(p::Ref{Ptr{Cvoid}})::Cint)
        check(@ccall libcertpolysolve.cps_options_create(o::Ref{Ptr{Cvoid}})::Cint)
        configure(o[], bits, goal, real_only, method, radius, max_work_bits, workers, time_limit)
        for (i, c) in enumerate(coeffs)
            setcoeff(p[], i-1, c)
        end
        check(@ccall libcertpolysolve.cps_solve(
            p[]::Ptr{Cvoid}, o[]::Ptr{Cvoid}, r::Ref{Ptr{Cvoid}})::Cint)
        return copyresult(r[], bits, goal, real_only)
    finally
        @ccall libcertpolysolve.cps_result_destroy(r[]::Ptr{Cvoid})::Cvoid
        @ccall libcertpolysolve.cps_options_destroy(o[]::Ptr{Cvoid})::Cvoid
        @ccall libcertpolysolve.cps_polynomial_destroy(p[]::Ptr{Cvoid})::Cvoid
    end
end
