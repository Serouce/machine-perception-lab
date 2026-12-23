using Pluto

function notebook_options(args)
    isempty(args) || args==["guide"] ||
        error("Для демонстрации запустите без аргумента, для учебника добавьте guide")
    name = isempty(args) ? "OneBitHearing.jl" : "HearingGuide.jl"
    (; host="127.0.0.1", notebook=joinpath(dirname(@__DIR__),name), threads=2,
       disable_writing_notebook_files=true)
end
if abspath(PROGRAM_FILE)==@__FILE__
    Pluto.run(; notebook_options(ARGS)...)
end
