# Описательная проверка зарегистрированной серии. Таблицы не изменяются.
include("recount_001.jl")
include("../src/OneBitHearing.jl")
using .OneBitHearing
using Statistics: median

const RUN = joinpath(dirname(@__DIR__),"results","001","run-01")
const SIDES = filter(!iszero,ANGLES)
const MS = Dict(88=>2,441=>10,4410=>100)

function profile(rows)
    bank,B = load_bank()
    peaks = Dict()
    for a in ANGLES,s in 1:32
        pair = map(h->filtered(noise(s),h),bank[a])
        for n in WINDOWS,b in (1,16)
            e = estimate(inputs(pair,n,b,B)...)
            lag,d,r,_ = rows[(a,s,n,b)]
            @assert (lag,d,r)==(isnothing(e.lag) ? "" : string(e.lag),string(e.decision),string(e.reason))
            top = sortperm(e.scores,rev=true)
            scores = e.scores[top]
            order = top .- 41
            peaks[a,s,n,b] = (; e.peaks, order, scores, gap=scores[1]-scores[2],
                                matches=round(Int,(scores[1]+1)*(n-40)/2))
        end
    end
    peaks
end

function countsets(rows,peaks)
    for n in WINDOWS
        println("\n",MS[n]," мс · угол, бит, верно / неверно / ничья / ноль, распределение одиночных пиков")
        for a in SIDES, b in (1,16)
            v = [rows[a,s,n,b] for s in 1:32]
            lags = [parse(Int,r[1]) for r in v if !isempty(r[1])]
            distribution = [(k,count(==(k),lags)) for k in sort(unique(lags))]
            counts = (count(r->r[4]=="1",v),count(r->r[3]=="ok" && r[4]=="0",v),
                      count(r->r[3]=="tie",v),count(r->r[3]=="zero",v))
            println(a,"° ",b," ",counts," ",distribution)
        end
        for cohort in (SIDES,(0,))
            pairs = [(rows[a,s,n,1],rows[a,s,n,16]) for a in cohort for s in 1:32]
            same = count(t->t[1][2]==t[2][2],pairs)
            exact = count(t->t[1][1]==t[2][1]!="",pairs)
            counts = [count(t->(t[1][4],t[2][4])==k,pairs) for k in (("1","1"),("1","0"),("0","1"),("0","0"))]
            println(cohort==(0,) ? "Центр" : "Боковые"," · те же решения ",same," · тот же уникальный пик ",exact," · оба / только 1 / только 16 / никто ",counts)
            for b in (1,16)
                keys = [(a,s,n,b) for a in cohort for s in 1:32]
                println(b," бит · слева, справа, ноль, ничья ",
                    [count(t->x in rows[t][2:3],keys) for x in ("left","right","zero","tie")])
                if cohort==SIDES
                    ties = [peaks[t].peaks for t in keys if rows[t][3]=="tie"]
                    one_side = count(p->minimum(p)>0 || maximum(p)<0,ties)
                    across = count(p->minimum(p)<0<maximum(p),ties)
                    zeros = count(p->0 in p,ties)
                    println("Ничьи одной стороны / обеих / содержат 0 ",(one_side,across,zeros))
                    for group in ((5,15,30,60),(60,),(5,))
                        pp = [peaks[t] for t in keys if abs(t[1]) in group]
                        println(group," · медианы высоты и отрыва ",
                                round.((median([p.scores[1] for p in pp]),median([p.gap for p in pp]));digits=6))
                    end
                end
            end
        end
    end
    println("\nПроверяемые примеры. Первыми идут три наибольшие оценки, включая повторы.")
    examples = [(-60,1,88),(-60,2,88),(-60,9,88),(5,1,88)]
    for a in ANGLES, s in 1:32, n in WINDOWS
        r = rows[a,s,n,1]
        if (a!=0 && (r[3]=="zero" || (n>88 && r[3]=="tie"))) || (a==0 && r[3]!="zero")
            push!(examples,(a,s,n))
        end
    end
    for k in examples, b in (1,16)
        p = peaks[k...,b]
        println(k," ",b," ",p.peaks," ",b==1 ? string(p.matches) : "—"," ",
                collect(zip(p.order[1:3],round.(p.scores[1:3];digits=6))))
    end
end

function mosaic(rows)
    io = IOBuffer()
    println(io,"""<svg xmlns="http://www.w3.org/2000/svg" width="960" height="888" viewBox="0 0 960 888" role="img" aria-labelledby="title desc">
    <title id="title">Однобитный ответ по каждому направлению и фрагменту</title>
    <desc id="desc">Три окна по восемь боковых направлений и 32 шума. На двух миллисекундах особенно трудны края. На десяти и ста осталось по две ничьих в разных столбцах.</desc>
    <rect width="960" height="888" rx="18" fill="#f8f7f0"/>
    <g fill="#13393b" font-family="Arial,sans-serif" font-size="16">
    <text x="32" y="41" font-size="26" font-weight="bold">Один бит · все 768 боковых проб</text>
    <text x="32" y="74">■ Верно</text><text x="143" y="74" fill="#ac3c17">× Другая сторона</text>
    <text x="321" y="74" fill="#804600">= Ничья</text><text x="435" y="74">0 Нулевой пик</text>
    <text x="631" y="74">○ Ошибка 16 бит на той же пробе</text>""")
    for (j,n) in enumerate(WINDOWS)
        y = 117+(j-1)*249
        println(io,"""<text x="29" y="$y" font-size="18" font-weight="bold">$(MS[n]) мс</text>""")
        for s in 1:32
            x = 105+26*(s-1)
            println(io,"""<text x="$(x+11)" y="$y" text-anchor="middle" font-size="14">$s</text>""")
            for (i,a) in enumerate(SIDES)
                yy = y+11+25*(i-1)
                s==1 && println(io,"""<text x="79" y="$(yy+16)" text-anchor="end">$(a>0 ? "+" : "−")$(abs(a))°</text>""")
                _,_,r,c = rows[a,s,n,1]
                color,label = c=="1" ? ("#18756e","") : r=="tie" ? ("#ffce77","=") :
                              r=="zero" ? ("#afc4d7","0") : ("#b33f1c","×")
                ink = label=="×" ? "#fff" : "#15373b"
                println(io,"""<rect x="$x" y="$yy" width="22" height="22" rx="3" fill="$color"/>""")
                isempty(label) || println(io,"""<text x="$(x+11)" y="$(yy+17)" fill="$ink" font-weight="bold" text-anchor="middle">$label</text>""")
                if rows[a,s,n,16][4]=="0"
                    println(io,"""<circle cx="$(x+11)" cy="$(yy+11)" r="7" fill="none" stroke="#fff" stroke-width="3"/>""")
                end
            end
        end
    end
    println(io,"""<text x="32" y="860">Строки — угол источника. Столбцы — начальное значение генератора шума, от 1 до 32.</text></g></svg>""")
    String(take!(io))
end

let rows = Recount.check(RUN)
    countsets(rows,profile(rows))
    svg = mosaic(rows)
    if isempty(ARGS)
        @assert svg==read(joinpath(dirname(RUN),"angles.svg"),String)
        println("Рисунок совпадает")
    else
        name=only(ARGS)
        ispath(name) && error("Нужен новый путь для SVG")
        write(name,svg)
    end
end
