using Pluto, Logging, Base64

const root = dirname(@__DIR__)
const settings = (host="127.0.0.1", notebook=joinpath(root, "Welcome.jl"), threads=2)

function figure_png(output)
    # Makie can send an inline PNG wrapped in an HTML <img> to Pluto.
    bytes = if output.mime == MIME"text/html"()
        encoded = match(r"data:image/png;base64,\s*([a-zA-Z0-9+/=]+)", output.body)
        @assert encoded !== nothing
        base64decode(encoded[1])
    else
        @assert output.mime == MIME"image/png"()
        copy(output.body)
    end
    @assert length(bytes) > 1000 && bytes[1:8] == [0x89,0x50,0x4e,0x47,0x0d,0x0a,0x1a,0x0a]
    return bytes
end

# Verify the same notebook without opening a browser or writing to the notebook.
function check_launch()
    started = Ref{Pluto.ServerStartEvent}()
    options = Pluto.Configuration.from_flat_kwargs(; settings..., launch_browser=false,
        disable_writing_notebook_files=true,
        on_event=e -> e isa Pluto.ServerStartEvent && (started[] = e))
    session = Pluto.ServerSession(; options)
    server = with_logger(NullLogger()) do
        Pluto.run!(session)
    end
    try
        port = started[].port
        base = "http://127.0.0.1:$port"
        @assert Pluto.HTTP.get(base * "/ping").status == 200
        notebook = only(values(session.notebooks))
        page = Pluto.HTTP.get(base * "/edit?id=$(notebook.notebook_id)&secret=$(session.secret)")
        @assert page.status == 200 && occursin("pluto", lowercase(String(page.body)))
        println("Pluto ", pkgversion(Pluto), " HTTP 200, waiting for cells")
        done = timedwait(() -> all(c -> !c.running && !c.queued && (c.errored || !isnothing(c.runtime)), notebook.cells),
            480; pollint=0.25)
        for c in notebook.cells
            println(c.cell_id, " ", c.output.mime, " ", c.runtime, " ns")
            c.errored && println(stderr, c.output.body)
        end
        @assert done == :ok && !any(c -> c.errored, notebook.cells)
        fetch_value(expr) = Pluto.WorkspaceManager.eval_fetch_in_workspace((session, notebook), expr)
        @assert realpath(fetch_value(:(Base.active_project()))) == realpath(joinpath(root, "Project.toml"))
        @assert fetch_value(:cycles) == 3
        plot = only(filter(c -> occursin("CairoMakie.lines!", c.code), notebook.cells))
        original = figure_png(plot.output)
        notebook.bonds[:cycles] = Dict("value" => 5)
        Pluto.set_bond_values_reactive(; session, notebook, bound_sym_names=[:cycles],
            is_first_values=[false], run_async=false)
        @assert fetch_value(:cycles) == 5 && !plot.errored && original != figure_png(plot.output)
        println("PASS: lab environment, DSP, WAV, reactive figure 3 -> 5")
    finally
        close(server)
    end
end

if ARGS == ["--check"]
    check_launch()
else
    Pluto.run(; settings...)
end
