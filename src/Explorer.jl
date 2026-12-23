module Explorer
include("OneBitHearing.jl")
using .OneBitHearing
using Random: Xoshiro, randperm
include("../scripts/recount_001.jl")

const RUN = joinpath(dirname(@__DIR__),"results","001","run-01")
const EXAMPLES = [(-60,2,88), (-60,1,88), (5,1,88), (-5,17,4410),
                  (60,18,4410), (0,1,88), (-60,9,88), (-5,11,441)]
const LABELS = Dict(:left=>"слева",:right=>"справа",:undetermined=>"не определено")

# Данные ниже содержат только числа и заранее заданные строки.
js(x::Real) = string(x)
js(x::AbstractString) = repr(String(x))
js(x::Union{AbstractVector,Tuple}) = "[" * join(js.(x),",") * "]"
js(::Nothing) = "null"
series(x) = collect(round.(x; digits=6))
describe(e) = (LABELS[e.decision],string(e.reason),e.lag,e.peaks)

function record(key, signals, B, rows)
    a,s,n = key
    bits = inputs(signals,n,1,B)
    one = estimate(bits...)
    wide = estimate(inputs(signals,n,16,B)...)
    if s != 0
        for (b,e) in ((1,one),(16,wide))
            lag,d,r,_ = rows[(a,s,n,b)]
            @assert lag == (isnothing(e.lag) ? "" : string(e.lag))
            @assert d == string(e.decision) && r == string(e.reason)
        end
    end
    matches = round.(Int,(one.scores .+ 1) .* ((n-40)/2))
    # Браузер показывает расчёт Julia. Полные биты, первые 88 исходных
    # значений и оценки 81 сдвига позволяют разобраться в каждой сцене.
    (a,s,n, map(x -> join(ifelse.(x,"+","−")),bits),
     map(x -> series(x[1:88]),signals),matches,series(wide.scores),
     describe(one),describe(wide))
end

function payload()
    rows = Recount.check(RUN)
    bank,B = load_bank()
    keys = [(a,s,n) for a in ANGLES for s in 1:32 for n in WINDOWS]
    rest = setdiff(keys,EXAMPLES)
    order = vcat(EXAMPLES,rest[randperm(Xoshiro(1001),length(rest))])
    @assert length(unique(order))==864
    channels = Dict((a,s) => map(h -> filtered(noise(s),h),bank[a]) for a in ANGLES for s in 1:32)
    records = [js(record(key,channels[key[1:2]],B,rows)) for key in order]
    push!(records,js(record((0,0,88),(ones(88),ones(88)),B,rows)))
    summary = [parse.(Int,split(line,',')[[1,2,3,4,5,6,8,9,10]]) for line in readlines(joinpath(RUN,"summary.csv"))[2:end]]
    "[" * join(records,",") * "]",js(summary)
end

function view()
    data,totals = payload()
    template = read(joinpath(@__DIR__,"explorer.html"),String)
    replace(template,"__DATA__"=>data,"__TOTALS__"=>totals)
end
end
