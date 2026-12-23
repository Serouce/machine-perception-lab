# Независимый пересчёт из CSV. Для него достаточно стандартной Julia.
module Recount
using SHA
const A = [-60,-30,-15,-5,0,5,15,30,60]
const N = [88,441,4410]

function check(dir)
    @assert !ispath(joinpath(dir,"run.incomplete"))
    root = dirname(@__DIR__)
    @assert read(joinpath(dir,"SPEC.md")) == read(joinpath(root,"specs","001-one-bit-hearing","SPEC.md"))
    metadata = readlines(joinpath(dir,"environment.txt"))
    checks = Dict(split(line,"  "; limit=2)[2] => first(split(line)) for line in metadata[6:end])
    expectedfiles = ["Project.toml","Manifest.toml","src/OneBitHearing.jl","scripts/run_001.jl",
        "specs/001-one-bit-hearing/SPEC.md","trials.csv","summary.csv"]
    append!(expectedfiles,["data/KEMAR/full/elev0/$(ear)0e$(lpad(mod(a,360),3,'0'))a.wav" for a in A for ear in "LR"])
    @assert length(checks)==length(expectedfiles)
    for file in expectedfiles
        path = joinpath(endswith(file,".csv") ? dir : root,file)
        @assert bytes2hex(sha256(read(path))) == checks[file]
    end
    lines = readlines(joinpath(dir,"trials.csv"))
    @assert popfirst!(lines) == "angle_deg,seed,window_samples,bits,lag_samples,decision,reason,correct"
    rows = Dict{NTuple{4,Int},NTuple{4,String}}()
    for line in lines
        cells = split(line,','; keepempty=true)
        @assert length(cells)==8
        key = Tuple(parse.(Int,cells[1:4]))
        @assert !haskey(rows,key)
        angle = key[1]
        lag,d,reason,hit = cells[5:end]
        if isempty(lag)
            @assert d=="undetermined" && reason in ("tie","no_energy")
        else
            k = parse(Int,lag)
            @assert abs(k)<=40 && reason==(k==0 ? "zero" : "ok")
            @assert d==(k==0 ? "undetermined" : k<0 ? "left" : "right")
        end
        @assert hit==(angle==0 ? "" : d==(angle>0 ? "right" : "left") ? "1" : "0")
        rows[key] = Tuple(cells[5:end])
    end
    @assert length(rows)==1728
    @assert Set(keys(rows))==Set(Iterators.product(A,1:32,N,(1,16)))
    summary = readlines(joinpath(dir,"summary.csv"))
    @assert popfirst!(summary)=="window_samples,bits,correct,wrong,undetermined,denominator,accuracy,center_left,center_right,center_undetermined"
    @assert length(summary)==6
    seen = Set{Tuple{Int,Int}}()
    for line in summary
        t = split(line,',')
        @assert length(t)==10
        n,b = parse.(Int,t[1:2])
        push!(seen,(n,b))
        sides = [(a,rows[(a,s,n,b)][2]) for a in A if a!=0 for s in 1:32]
        center = [rows[(0,s,n,b)][2] for s in 1:32]
        good = count(x -> (x[1]<0 && x[2]=="left") || (x[1]>0 && x[2]=="right"),sides)
        bad = count(x -> (x[1]>0 && x[2]=="left") || (x[1]<0 && x[2]=="right"),sides)
        unknown = count(x -> x[2]=="undetermined",sides)
        @assert good+bad+unknown==256
        @assert parse.(Int,t[3:6]) == [good,bad,unknown,256]
        @assert parse(Float64,t[7]) == good/256
        @assert parse.(Int,t[8:10]) == [count(==(d),center) for d in ("left","right","undetermined")]
        if n==4410 && b==1
            println("H1 ",good,"/256 · ",good/256>=0.90)
        end
    end
    @assert length(seen)==6
    println(basename(dir)," · 1728 ключей · 1536 боковых + 192 центральных · 25 SHA-256")
    rows
end
end

if abspath(PROGRAM_FILE)==@__FILE__
    isempty(ARGS) && error("Укажите каталоги результатов")
    tables = Recount.check.(ARGS)
    @assert all(==(first(tables)),tables)
    println("Сверены все поля и сводки")
end
