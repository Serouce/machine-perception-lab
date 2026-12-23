### A Pluto.jl notebook ###
# v1.1.2

using Markdown
using InteractiveUtils

# This Pluto notebook uses @bind for interactivity. When running this notebook outside of Pluto, the following 'mock version' of @bind gives bound variables a default value (instead of an error).
macro bind(def, element)
    #! format: off
    return quote
        local iv = try Base.loaded_modules[Base.PkgId(Base.UUID("6e696c72-6542-2067-7265-42206c756150"), "AbstractPlutoDingetjes")].Bonds.initial_value catch; b -> missing; end
        local el = $(esc(element))
        global $(esc(def)) = Core.applicable(Base.get, el) ? Base.get(el) : iv(el)
        el
    end
    #! format: on
end

# ╔═╡ 6363b0b2-d44e-415a-8800-127d17ed2ed6
begin
    import Pkg
    Pkg.activate(@__DIR__; io=devnull)
    import PlutoUI, CairoMakie, DSP, WAV
    nothing
end

# ╔═╡ 5d10be9f-2187-4d87-ab33-4b6655ac205a
md"""
# Machine Perception Lab

**Проверка среды** · Подвинь ползунок. Число волн на графике должно измениться.
"""

# ╔═╡ 03208845-e727-4671-9814-ecec908c25c4
md"""Число волн $(@bind cycles PlutoUI.Slider(1:8, default=3, show_value=true))"""

# ╔═╡ aac08221-ab5a-4ff4-9536-42c8526ef82b
let
    x = range(0, 1, length=601)
    fig = CairoMakie.Figure(size=(680, 235), backgroundcolor=:white)
    ax = CairoMakie.Axis(fig[1,1], xlabel="Время, с", ylabel="Амплитуда",
        xticks=0:0.2:1, yticks=[-1, 0, 1], topspinevisible=false, rightspinevisible=false)
    CairoMakie.lines!(ax, x, sinpi.(2 .* cycles .* x), color="#086A80", linewidth=3)
    fig
end

# ╔═╡ 5f8c6554-e23e-419d-8188-781654273bf4
let
    path = joinpath(@__DIR__, "data", "KEMAR", "full", "elev0", "L0e000a.wav")
    signal, rate, bits, _ = WAV.wavread(path)
    @assert size(signal, 2) == 1 && rate == 44100 && bits == 16
    @assert DSP.conv([1., 2.], [1., 1.]) ≈ [1., 3., 2.]
    md"""
    **Готово.** Julia $(VERSION) загрузила библиотеки. Проверка обработки сигнала прошла.
    Прочитан контрольный WAV-файл MIT KEMAR · $(Int(rate)) Гц · $(bits) бит.

    Измерения хранятся в `data/KEMAR/full`. Авторы набора — Bill Gardner и Keith Martin,
    [MIT Media Lab, 1994](https://sound.media.mit.edu/resources/KEMAR.html).

    Чтобы завершить сеанс, нажми **Ctrl+C** в окне запуска Pluto.
    """
end

# ╔═╡ Cell order:
# ╟─5d10be9f-2187-4d87-ab33-4b6655ac205a
# ╟─03208845-e727-4671-9814-ecec908c25c4
# ╟─6363b0b2-d44e-415a-8800-127d17ed2ed6
# ╟─aac08221-ab5a-4ff4-9536-42c8526ef82b
# ╟─5f8c6554-e23e-419d-8188-781654273bf4
