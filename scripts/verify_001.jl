# Допуски объявлены до чтения данных. Они не участвуют в принятии решения.
const SCORE_ATOL = 5e-14
const WAVE_ATOL = 1e-12
include("recount_001.jl")
include("../src/OneBitHearing.jl")
include("../test/reference.jl")
using .OneBitHearing

function verify(dirs)
    length(dirs)>=2 || error("Укажите как минимум два каталога")
    @assert allunique(realpath.(dirs))
    tables = Recount.check.(dirs)
    bank,B = load_bank()
    ref = Dict(a=>(Reference.read_ear(a,'L'),Reference.read_ear(a,'R')) for a in keys(Reference.IDS))
    @assert bank==ref
    bound = maximum(sum(abs.(h)) for ears in values(ref) for h in ears)
    @assert B==bound
    maxwave = maxsign = maxpcm = 0.0
    checks = nvalid = 0
    for s in 1:32
        x = Reference.source(s)
        @assert x==noise(s)
        for a in sort(collect(keys(ref)))
            raw = map(h->Reference.crop(x,h),ref[a])
            main = map(h->filtered(x,h),bank[a])
            for ear in 1:2
                maxwave = max(maxwave,maximum(abs,raw[ear]-main[ear]))
                @assert maxwave<=WAVE_ATOL && maximum(abs,raw[ear])<=bound
            end
            for n in (88,441,4410), b in (1,16)
                key = (a,s,n,b)
                pair = map(y->Reference.convert_window(y,b,n,bound),raw)
                observed = inputs(main,n,b,B)
                @assert pair==observed key
                actual = estimate(observed...)
                oracle = Reference.scores(pair...,b)
                @assert Set(findall(isfinite,actual.scores) .- 41)==Set(keys(oracle)) key
                for (k,v) in oracle
                    delta = abs(v-actual.scores[k+41])
                    @assert delta <= SCORE_ATOL (key,k,delta)
                    b==1 ? (maxsign=max(maxsign,delta)) : (maxpcm=max(maxpcm,delta))
                    nvalid += 1
                end
                peaks,k,side,why = Reference.answer(oracle,b)
                @assert (actual.peaks,actual.lag,actual.decision,actual.reason)==(peaks,k,side,why) key
                hit = a==0 ? "" : ((a>0 && side==:right)||(a<0 && side==:left)) ? "1" : "0"
                expected = (isnothing(k) ? "" : string(k),string(side),string(why),hit)
                for table in tables
                    @assert table[key]==expected (key,table[key],expected)
                end
                checks += 1
            end
        end
    end
    @assert checks==1728
    println("PASS · ",checks," ключей × ",length(tables)," таблицы · ",nvalid," допустимых сдвигов")
    println("Максимум |Δ| · свёртка ",maxwave," · знаки ",maxsign," · 16 бит ",maxpcm)
end
verify(ARGS)
