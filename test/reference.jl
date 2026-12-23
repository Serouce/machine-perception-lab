module Reference
using Random: Xoshiro

# Отдельно заданная таблица SPEC, без функций из src.
const IDS = Dict(-60=>"300",-30=>"330",-15=>"345",-5=>"355",0=>"000",
                 5=>"005",15=>"015",30=>"030",60=>"060")

function read_ear(a,side)
    name = string(side,"0e",IDS[a],"a.wav")
    path = joinpath(@__DIR__,"..","data","KEMAR","full","elev0",name)
    # Ровно этот набор содержит исходные PCM с 44-байтовым заголовком.
    open(path,"r") do f
        tag() = String(read(f,4))
        u16() = ltoh(read(f,UInt16))
        u32() = ltoh(read(f,UInt32))
        @assert tag()=="RIFF" && u32()==1060 && tag()=="WAVE"
        @assert tag()=="fmt " && u32()==16 && u16()==1 && u16()==1
        @assert u32()==44100 && u32()==88200 && u16()==2 && u16()==16
        @assert tag()=="data" && u32()==1024
        values = [Float64(ltoh(read(f,Int16)))/32767 for _ in 1:512]
        @assert eof(f)
        values
    end
end

function source(s)
    x = rand(Xoshiro(s), Float64, 4921)
    [v+v-1 for v in x]
end
function crop(x,h)
    # Первое полное перекрытие имеет 512 слагаемых от x[1] до x[512].
    y = zeros(4410)
    for j in eachindex(y)
        v = 0.0
        for t in 0:511
            v += x[j+t] * h[512-t]
        end
        y[j] = v
    end
    y
end
function convert_window(x,b,n,scale)
    b == 1 ? [x[j] >= 0 for j in 1:n] :
             [round(Int16, x[j]*32767/scale) for j in 1:n]
end

function scores(left,right,b)
    result = Dict{Int,Float64}()
    m = length(left)-40
    for shift in -40:40
        misses = 0
        xy = xx = yy = Int64(0)
        for t in 1:m
            i,j = shift < 0 ? (t,t-shift) : (t+shift,t)
            if b == 1
                misses += xor(left[i],right[j])
            else
                # Только в эталоне. Точные суммы в Int64, максимум
                # 4370 × 32767² < 2^53. Под корнем умножаем Float64.
                x,y = Int64(left[i]),Int64(right[j])
                xy += x*y
                xx += x*x
                yy += y*y
            end
        end
        if b == 1
            result[shift] = 1.0 - 2.0*misses/m
        elseif xx > 0 && yy > 0
            result[shift] = xy / sqrt(Float64(xx)*Float64(yy))
        end
    end
    result
end

function answer(values,b)
    isempty(values) && return (Int[],nothing,:undetermined,:no_energy)
    best = maximum(last,values)
    winners = sort([k for (k,v) in values if b==1 ? v==best : abs(v-best)<=1e-12])
    length(winners)>1 && return (winners,nothing,:undetermined,:tie)
    k = first(winners)
    k == 0 && return (winners,0,:undetermined,:zero)
    (winners,k,k < 0 ? :left : :right,:ok)
end
end
