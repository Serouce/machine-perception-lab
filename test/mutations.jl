# Мутации существуют только в строках памяти в отдельных модулях.
function mutant(before,after)
    path = joinpath(@__DIR__,"..","src","OneBitHearing.jl")
    code = read(path,String)
    @assert count(before,code)==1
    Base.include_string(Module(),replace(code,before=>after),path)
end

@testset "D · независимые известные входы" begin
    @test Reference.IDS[-60]=="300"
    @test Reference.IDS[-5]=="355"
    @test Reference.read_ear(-5,'R')==load_bank()[1][-5][2]
    x = Float64.(1:4921)
    h = zeros(512)
    h[1] = 2
    h[512] = -3
    for y in (Reference.crop(x,h),filtered(x,h))
        @test y ≈ 2 .* x[512:4921] .- 3 .* x[1:4410]
    end
    z = zeros(Int16,88)
    p = copy(z); p[1] = 32767
    @test Reference.answer(Reference.scores(z,z,16),16)[4] == :no_energy
    @test Reference.scores(p,p,16) == Dict(0=>1.0)
    @test findall(isfinite,estimate(p,p).scores)==[41]
    @test Reference.answer(Reference.scores(p,p,16),16)[4]==:zero
    f = rand(Xoshiro(56),88) .- 0.5
    g = rand(Xoshiro(57),88) .- 0.5
    @test estimate(signs(f),signs(g)).scores==estimate(signs(99f),signs(0.9g)).scores
end

@testset "D · ловушки для трёх ошибок" begin
    R = bitrand(Xoshiro(311),144)
    L = BitVector([falses(7);R[1:end-7]])
    expected = Reference.answer(Reference.scores(L,R,1),1)
    @test expected == ([7],7,:right,:ok)
    @test estimate(L,R).lag==expected[2]
    swapped = mutant("L[1+a:m+a],R[1+b:m+b]","R[1+a:m+a],L[1+b:m+b]")
    off = mutant("a,b = max(k,0),max(-k,0)","a,b = max(k-1,0),max(-k,0)")
    tied = mutant("length(peaks) == 1 ? only(peaks) : nothing","first(peaks)")
    @test Base.invokelatest(swapped.estimate,L,R).lag==-7 != expected[2]
    @test Base.invokelatest(off.estimate,L,R).lag==8 != expected[2]
    v = trues(88)
    @test Reference.answer(Reference.scores(v,v,1),1)[4] == estimate(v,v).reason == :tie
    @test Base.invokelatest(tied.estimate,v,v).lag == -40
    @test Base.invokelatest(tied.estimate,v,v).reason != :tie
end
