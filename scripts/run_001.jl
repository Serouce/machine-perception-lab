using SHA
include(joinpath(@__DIR__,"..","src","OneBitHearing.jl"))
using .OneBitHearing

function save_csv(file,rows)
    open(file,"w") do io
        println(io,join(keys(first(rows)),','))
        for r in rows
            println(io,join((isnothing(x) ? "" : string(x) for x in r),','))
        end
    end
end

function run_series(dest)
    root = dirname(@__DIR__)
    VERSION == v"1.13.5" || error("По протоколу нужна Julia 1.13.5")
    ispath(dest) && error("Каталог уже существует. Укажите новое имя.")
    label = basename(normpath(dest))
    occursin(r"^[a-zA-Z0-9_-]+$",label) || error("Имя запуска должно быть простым")
    spec = joinpath(root,"specs","001-one-bit-hearing","SPEC.md")
    digest(file) = bytes2hex(sha256(read(file)))
    @assert digest(spec) == "b5ac5a114e81ef574d69723515222089c5cceff49f4bec2615b79cd95ddc4b33"
    revision = readchomp(`git -C $root rev-parse HEAD`)
    @assert occursin(r"^[0-9a-f]{40}$",revision)
    bank,B = load_bank()
    mkpath(dirname(abspath(dest)))
    mkdir(dest)
    marker = joinpath(dest,"run.incomplete")
    write(marker,"Неполный запуск. Используйте другой каталог.")
    rows = measure(bank,B)
    @assert length(rows) == length(Set(Tuple(r)[1:4] for r in rows)) == 1728
    totals = summarize(rows)
    save_csv(joinpath(dest,"trials.csv"),rows)
    save_csv(joinpath(dest,"summary.csv"),totals)
    cp(spec,joinpath(dest,"SPEC.md"))
    open(joinpath(dest,"environment.txt"),"w") do io
        println(io,"Julia ",VERSION," / ",Sys.KERNEL," / ",Sys.ARCH)
        println(io,"git HEAD ",revision)
        println(io,"julia --startup-file=no --project=. scripts/run_001.jl results/001/",label)
        println(io,"B = ",B,"; DSP.conv algorithm=direct")
        println(io,"SHA-256")
        for path in ("Project.toml","Manifest.toml","src/OneBitHearing.jl","scripts/run_001.jl",
                     "specs/001-one-bit-hearing/SPEC.md")
            println(io,digest(joinpath(root,path)),"  ",path)
        end
        for a in ANGLES, ear in ('L','R')
            name = wavname(a,ear)
            println(io,digest(joinpath(OneBitHearing.WAV_DIR,name)),"  data/KEMAR/full/elev0/",name)
        end
        for name in ("trials.csv","summary.csv")
            println(io,digest(joinpath(dest,name)),"  ",name)
        end
    end
    rm(marker)
    println(label," · ",length(rows)," строк · B = ",B)
    print(read(joinpath(dest,"summary.csv"),String))
end

length(ARGS)==1 || error("Укажите новый каталог запуска")
run_series(only(ARGS))
