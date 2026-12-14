using Test
import CertPolySolve as CPS

@testset "Numbers and multiplicity" begin
    @test CPS.roots([-2,0,1]) ≈ ComplexF64[-sqrt(2), sqrt(2)]
    @test CPS.realroots([1,0,1]) == Float64[]
    @test CPS.roots(ComplexF64[-im, 1]) == [im]
    @test CPS.roots([1,0,1]) == [-im, im]
    @test CPS.roots([4]) == ComplexF64[]
    @test CPS.roots([-1,3,-3,1]) == fill(1, 3)
    @test CPS.roots_with_multiplicities([-1,3,-3,1]) == [(1, 3)]
    @test (@inferred CPS.roots(Float64, [-2,0,1])) isa Vector{ComplexF64}
    @test (@inferred CPS.roots(BigFloat, [-2,0,1])) isa Vector{Complex{BigFloat}}
    @test CPS.realroots(Float32[-2,0,1]) ≈ [-sqrt(2),sqrt(2)]
    @test CPS.realroots(@view [0,1,-1][2:3]) == [1]
    @test CPS.roots(Float64, [-2,0,1]; bits=200) isa Vector{ComplexF64}
end

@testset "Precision and exact coefficients" begin
    q = 1 - 1//big(2)^120
    p = [q, -2, 1]
    s = CPS.solve(p; bits=128)
    @test s.goal_met && s.complete
    @test getfield.(s.regions, :multiplicity) == [1, 1]
    @test CPS.roots(Float64, s) == [1,1]
    @test real.(CPS.roots(s)) == [1-1//big(2)^60, 1+1//big(2)^60]
    @test CPS.roots_with_multiplicities(Float64.(p)) == [(1, 2)]
    cluster = CPS.solve(p; goal=:clusters, radius=0.1)
    @test only(cluster.regions).count == 2
    @test only(cluster.regions).multiplicity === nothing
    @test_throws ArgumentError CPS.roots_with_multiplicities(cluster)
    for x in (big(2)^1200, 1//big(2)^1200)
        line = CPS.solve([-x, 1])
        @test_throws OverflowError CPS.roots(Float64, line)
        @test only(CPS.roots(BigFloat, line)) == x
    end
    @test CPS.realroots([-1//3, 1]; bits=192) ≈ [BigFloat(1//3; precision=192)]
    @test CPS.realroots([-(big(2)^100 + 1), 1]; bits=160) == [big(2)^100 + 1]
    high = BigFloat(q; precision=180)
    # Unary negation and one(high) use the ambient precision in Julia.
    line = [high, BigFloat(-1; precision=180)]
    @test precision(only(CPS.realroots(line))) == 180
    @test only(CPS.realroots(line)) == high
    @test only(CPS.roots([complex(-high, high), 1])) == complex(high, -high)
    @test only(CPS.realroots(BigFloat, [-0.1, 1]; bits=128)) == BigFloat(0.1)
    @test only(CPS.realroots(BigFloat, [-0.1, 1]; bits=128)) != 1//10
end

@testset "Outcomes, contracts and ownership" begin
    @test_throws ArgumentError CPS.roots(Float64[])
    @test_throws ArgumentError CPS.solve([NaN, 1])
    @test_throws ArgumentError CPS.solve([1.0, Inf])
    @test_throws ArgumentError CPS.solve([1, 1]; method=:bogus)
    @test_throws ArgumentError CPS.solve([1, 1]; goal=:clusters)
    @test_throws ArgumentError CPS.solve([1, 1]; workers=0)
    @test CPS.solve([0,0]).termination === :zero_polynomial
    @test_throws CPS.SolveError CPS.roots([0,0])
    @test CPS.solve(ComplexF64[-im, 1]; real_only=true).termination === :unsupported_query
    stopped = CPS.solve([-2,0,1]; bits=1000, max_work_bits=32)
    @test !stopped.goal_met
    @test_throws CPS.SolveError CPS.roots(stopped)
    iso = CPS.solve([-2,0,1]; goal=:isolation)
    @test iso.complete && iso.goal_met
    @test_throws ArgumentError CPS.roots(iso)
    @test CPS.solve([-2,0,1]; goal=:clusters, radius=1e-6).goal_met
    s = CPS.solve([-1,0,0,0,0,1]; workers=2)
    GC.gc()
    @test sum(r.count for r in s.regions) == 5
    @test all(z -> abs(z^5-1) < 1e-12, CPS.roots(s))
    @test !isempty(first(s.regions).certificate)
end

import Polynomials
import Nemo
import IntervalArithmetic as IA

@testset "Optional extensions" begin
    @test CPS.roots(Polynomials.Polynomial([1,0,1])) == [-im, im]
    @test CPS.solve(Polynomials.Polynomial([0])).termination === :zero_polynomial
    for field in (Nemo.QQ, Nemo.ZZ)
        R, x = Nemo.polynomial_ring(field, "x")
        @test CPS.roots_with_multiplicities((x-1)^3) == [(1,3)]
        @test CPS.solve(R(0)).termination == :zero_polynomial
    end
    _, x = Nemo.polynomial_ring(Nemo.QQ, "x")
    @test CPS.realroots(3x-1) ≈ [1/3]
    # Critical points of z^7 + 7z^4 + 28z. Enclose the mean-value ratio at zero.
    sol = CPS.solve([28,0,0,28,0,0,7]; bits=100)
    @test length(sol.regions) == 3
    C = Nemo.AcbField(192)
    for r in sol.regions
        @test r.multiplicity == 2
        a = IA.interval(BigFloat, r.enclosure)
        t = a*a*a
        q = abs(t*(t+IA.interval(7))+IA.interval(28))/IA.interval(28)
        @test IA.isguaranteed(q) && 16//25 < IA.inf(q) <= 9//14 <= IA.sup(q) < 13//20
        u = C(r.enclosure)^3
        @test Nemo.contains(abs(u*(u+7)+28)/28, 9//14)
    end
end
