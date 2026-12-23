module OneBitHearing

using Random: Xoshiro
using DSP: conv
using WAV: wavread

export ANGLES, WINDOWS, LAGS, signs, quantize, estimate, h1,
       wavname, load_bank, noise, filtered, inputs, measure, summarize

const ANGLES = (-60,-30,-15,-5,0,5,15,30,60)
const WINDOWS = (88,441,4410)
const LAGS = -40:40
const ROOT = dirname(@__DIR__)
const WAV_DIR = joinpath(ROOT,"data","KEMAR","full","elev0")

# Два самостоятельных входа. Бит равен единице также для ±0.
signs(x) = BitVector(x .>= 0)
function quantize(x, B)
    B > 0 && maximum(abs,x) <= B + 32eps(B) || throw(ArgumentError("шкала B"))
    round.(Int16, 32767 .* x ./ B)
end

function resolve(scores, tolerance)
    valid = findall(isfinite,scores)
    if isempty(valid)
        return (; scores, peaks=Int[], lag=nothing, decision=:undetermined, reason=:no_energy)
    end
    top = maximum(scores[valid])
    peaks = [LAGS[i] for i in valid if top - scores[i] <= tolerance]
    lag = length(peaks) == 1 ? only(peaks) : nothing
    reason = isnothing(lag) ? :tie : lag == 0 ? :zero : :ok
    decision = reason != :ok ? :undetermined : lag > 0 ? :right : :left
    (; scores, peaks, lag, decision, reason)
end

# Фиксированное M даже при k=0. Аргументы сравнения уже обрезаны до M.
function similarity(l::AbstractVector{Bool}, r::AbstractVector{Bool})
    matches = sum(l[i] == r[i] for i in eachindex(l))
    (2matches - length(l)) / length(l)
end
function similarity(l::AbstractVector{Int16}, r::AbstractVector{Int16})
    lr = ll = rr = 0.0
    for i in eachindex(l)
        x, y = Float64(l[i]), Float64(r[i])
        lr += x*y
        ll += x*x
        rr += y*y
    end
    ll == 0 || rr == 0 ? NaN : lr / (sqrt(ll)*sqrt(rr))
end

function estimate(L::T,R::T) where T<:Union{BitVector,Vector{Int16}}
    length(L) == length(R) || throw(DimensionMismatch("разные окна"))
    m = length(L)-40
    m > 0 || throw(ArgumentError("нужно хотя бы 41 значение"))
    scores = map(LAGS) do k
        a,b = max(k,0),max(-k,0)
        @views similarity(L[1+a:m+a],R[1+b:m+b])
    end
    resolve(scores, T === BitVector ? 0.0 : 1e-12)
end

function wavname(angle,ear)
    angle in ANGLES && ear in ('L','R') || throw(ArgumentError("направление или ухо"))
    string(ear,"0e",lpad(mod(angle,360),3,'0'),"a.wav")
end
function response(angle,ear)
    y, fs, bits, _ = wavread(joinpath(WAV_DIR,wavname(angle,ear)); format="double")
    @assert fs == 44100 && size(y)==(512,1) && bits == 16
    @assert eltype(y) == Float64 && maximum(abs,y) <= 1
    vec(y)
end
function load_bank()
    bank = Dict(a => (response(a,'L'),response(a,'R')) for a in ANGLES)
    B = maximum(sum(abs,h) for pair in values(bank) for h in pair)
    bank, B
end

noise(seed) = 2 .* rand(Xoshiro(seed), Float64, 4921) .- 1
function filtered(x,h)
    @assert length(x)==4921 && length(h)==512
    conv(x,h; algorithm=:direct)[512:4921]
end
function inputs(pair,n,bits,B)
    n in WINDOWS && bits in (1,16) || throw(ArgumentError("окно или разрядность"))
    map(pair) do channel
        segment = @view channel[1:n]
        bits == 1 ? signs(segment) : quantize(segment,B)
    end
end

function measure(bank,B)
    rows = NamedTuple[]
    sources = noise.(1:32)
    for angle in ANGLES, seed in 1:32
        pair = map(h -> filtered(sources[seed],h), bank[angle])
        for n in WINDOWS, bits in (1,16)
            e = estimate(inputs(pair,n,bits,B)...)
            truth = angle > 0 ? :right : :left
            correct = angle == 0 ? nothing : Int(e.decision == truth)
            push!(rows, (; angle_deg=angle,seed,window_samples=n,bits,
                         lag_samples=e.lag,e.decision,e.reason,correct))
        end
    end
    rows
end

function summarize(rows)
    totals = NamedTuple[]
    for n in WINDOWS, b in (1,16)
        subset = filter(r -> r.window_samples==n && r.bits==b, rows)
        sides = filter(r -> r.angle_deg!=0, subset)
        center = filter(r -> r.angle_deg==0, subset)
        @assert length(sides)==256 && length(center)==32
        correct = sum(r.correct for r in sides)
        abstain = count(r -> r.decision==:undetermined, sides)
        wrong = length(sides)-correct-abstain
        counts = map(d -> count(r -> r.decision==d, center), (:left,:right,:undetermined))
        push!(totals, (; window_samples=n,bits=b,correct,wrong,undetermined=abstain,
              denominator=length(sides),accuracy=correct/length(sides),
              center_left=counts[1],center_right=counts[2],center_undetermined=counts[3]))
    end
    totals
end
h1(correct::Integer) = 0 <= correct <= 256 ? 10correct >= 9*256 : throw(ArgumentError("0…256"))

end
