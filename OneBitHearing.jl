### A Pluto.jl notebook ###
# v1.1.2

using Markdown
using InteractiveUtils

# ╔═╡ 6cd772e2-cbed-4387-8d79-4c44c7c990d9
begin
    import Pkg
    Pkg.activate(@__DIR__; io=devnull)
    explorer = include(joinpath(@__DIR__, "src", "Explorer.jl"))
    nothing
end

# ╔═╡ d9c0dbcc-b286-4994-a938-c9c8947c9b9b
Base.HTML(explorer.view())

# ╔═╡ Cell order:
# ╟─d9c0dbcc-b286-4994-a938-c9c8947c9b9b
# ╟─6cd772e2-cbed-4387-8d79-4c44c7c990d9
