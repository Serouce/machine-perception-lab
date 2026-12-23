include("../src/Explorer.jl")
using SHA

# Результат — автономная страница. Значения и решения рассчитаны в Julia.
function document()
    prefix = """
    <!doctype html>
    <html lang="ru">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
    <title>С какой стороны звук? · Machine Perception Lab</title>
    <style>body{margin:0;background:#e9eee9;padding:clamp(6px,2vw,28px)}main{max-width:1000px;margin:auto}</style>
    </head><body><main>
    <noscript>Включите JavaScript, чтобы двигать ряды знаков и раскрывать ответы.</noscript>
    """
    prefix * Explorer.view() * "</main></body></html>\n"
end
function export_view(args)
    html = document()
    if isempty(args)
        @assert html==read(joinpath(dirname(@__DIR__),"demo","index.html"),String)
        println("Экспорт совпадает")
    else
        name = only(args)
        ispath(name) && error("Укажите свободное имя файла")
        mkpath(dirname(abspath(name)))
        write(name,html)
    end
    println("HTML SHA-256 ",bytes2hex(sha256(html)))
end
export_view(ARGS)
