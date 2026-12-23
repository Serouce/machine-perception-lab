using Test, Random
include("reference.jl")
include(joinpath(@__DIR__, "..", "src", "OneBitHearing.jl"))
using .OneBitHearing

@testset "EXP-001" begin
    include("mutations.jl")
    @testset "R1 · задержка слева, замена каналов, границы" begin
        r = rand(Xoshiro(933), -90:90, 176)
        for d in (7, 40)
            l = [fill(-1,d); r[1:end-d]]
            for convert_pair in (signs, x -> Int16.(x))
                L, R = convert_pair(l), convert_pair(r)
                a, b = estimate(L,R), estimate(R,L)
                @test (a.lag,a.decision,a.reason) == (d,:right,:ok)
                @test (b.lag,b.decision,b.reason) == (-d,:left,:ok)
                @test a.scores ≈ reverse(b.scores)
                @test a.scores[41+d] ≈ 1
                @test estimate(R,R).reason === :zero
            end
        end
        for v in (trues(88), fill(Int16(-2),88))
            a = estimate(v,v)
            @test a.peaks == collect(-40:40)
            @test (a.lag,a.decision,a.reason) === (nothing,:undetermined,:tie)
        end
        z = zeros(Int16,88)
        @test estimate(z,z).reason === :no_energy
        z[end] = 3
        @test all(isnan, estimate(z,z).scores)
        @test_throws ArgumentError estimate(trues(40),trues(40))
        @test_throws DimensionMismatch estimate(trues(88),trues(89))
    end
    @testset "R2 · только биты и ручной подсчёт" begin
        x = [-2.,0.,-0.,0.001,3.]
        @test signs(x) == Bool[0,1,1,1,1]
        l = repeat(x, 10)
        r = reverse(l)
        @test signs(l) isa BitVector
        @test estimate(signs(l),signs(r)).scores == estimate(signs(9l),signs(0.3r)).scores
        @test_throws MethodError estimate(l,r)
        @test_throws MethodError estimate(signs(l),signs(r),5)
        # N=44, M=4. При +2 сравниваем + - + + с + + + +.
        L = [falses(2); Bool[1,0,1,1]; falses(38)]
        @test estimate(BitVector(L),trues(44)).scores[43] == 0.5
        @test estimate(trues(44),BitVector(L)).scores[39] == 0.5
        @test estimate(trues(44),falses(44)).scores == fill(-1.,81)
    end
    @testset "Граница ничьей и H1" begin
        s = fill(-1.,81)
        s[3] = 0.0
        s[81] = -1e-12
        @test OneBitHearing.resolve(s,1e-12).reason == :tie
        s[81] = -nextfloat(1e-12)
        @test OneBitHearing.resolve(s,1e-12).lag == -38
        @test !h1(230)
        @test h1(231)
        @test_throws ArgumentError h1(257)
    end
    @testset "R3 · данные и единая шкала" begin
        @test wavname(-30,'L') == "L0e330a.wav"
        @test wavname(-5,'R') == "R0e355a.wav"
        @test wavname(0,'L') == "L0e000a.wav"
        bank, B = load_bank()
        @test length(bank) == 9 && B > 0
        @test all(length(h)==512 for pair in values(bank) for h in pair)
        @test quantize([-B,0.,B],B) == Int16[-32767,0,32767]
        @test_throws ArgumentError quantize([2B],B)
        x = noise(1)
        @test length(x) == 4921 && all(abs.(x) .<= 1)
        @test x == 2 .* rand(Xoshiro(1), Float64, 4921) .- 1
        h = zeros(512); h[end] = 1
        @test filtered(x,h) ≈ x[1:4410]
        q = filtered(x,bank[-30][1])
        @test length(q) == 4410 && maximum(abs,q) <= B
        @test q[1] ≈ sum(x[512:-1:1] .* bank[-30][1])
        @test q[end] ≈ sum(x[4921:-1:4410] .* bank[-30][1])
    end
end
