# Machine Perception Lab · One-bit hearing

[По-русски](README.ru.md) · [Protocol](specs/001-one-bit-hearing/SPEC.md) · [Report](results/001/REPORT.md) · [Verification](results/001/VERIFICATION.md)

**Can you tell which side a sound came from if each ear keeps only plus and minus signs?** Move one row of signs until you find a good match. Make a prediction, then reveal the source and compare the two algorithms.

**[Download the offline experiment](demo/index.html)** and open the saved HTML file in a browser with JavaScript enabled. It contains all 864 paired scenes. No Julia, network, audio playback or account is needed to explore them. The controls, notebooks and research notes are in Russian.

![Trial 1 starts with two rows of signs and the answer hidden](demo/start.png)

Use the slider or arrow keys to shift the rows. Light pairs match. The small ‹ and › buttons move through the signs without affecting the count. Choose **Слева** (left), **Справа** (right) or **Не знаю** (unsure). Press **Открыть ответ** to see the source, waveforms, peaks and scores. **К итогам серии** takes you to the summary. Changing trials hides the answer again.

<details>
<summary>What happened in trial 1? Find the two source rows.</summary>

![The signs-only method picks left while the amplitude-aware method picks right](demo/answers.png)

The source is on the left. A shift of −22 gives 35 matches out of 48. The 16-bit score peaks slightly higher at +37 than at −22. This is its only wrong-side answer in the series. Look up `-60,2,88,1` and `-60,2,88,16` in [lines 8 and 9](results/001/run-01/trials.csv#L8-L9). The four fields are azimuth, random seed, window length and bit depth. Try trial 2 for a tie or trial 3 for a worked example in the guide.

</details>

## Results

Each row compares the same 256 lateral trials. Abstentions stay in the denominator. An additional 32 front-center trials per setting are reported separately.

| Window | 1-bit correct | Wrong / abstained | 16-bit correct | Wrong / abstained |
|---|---:|---:|---:|---:|
| 2 ms | 213 (83.20%) | 9 / 34 | 255 (99.61%) | 1 / 0 |
| 10 ms | 254 (99.22%) | 0 / 2 | 256 (100%) | 0 / 0 |
| 100 ms | 254 (99.22%) | 0 / 2 | 256 (100%) | 0 / 0 |

The one-bit method met the predefined 90% criterion at 100 ms. At 2 ms it struggled most at ±60°. At 10 and 100 ms it abstained twice, on different trials. See the [map of all lateral trials](results/001/angles.svg).

The experiment uses a single static white-noise source and one fixed KEMAR head. The same 32 sounds are reused across nine frontal azimuths and three nested windows. The experiment measures side classification in this simulation. It cannot establish human hearing performance, the minimum useful observation time, or performance on speech or in added noise.

## Run the Pluto notebooks

Use Julia 1.13.5 from the project root. Restore the packages once with `julia --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'`. An initial download may be needed. [Project.toml](Project.toml) lists dependencies and [Manifest.toml](Manifest.toml) pins versions.

    julia --startup-file=no --project=. scripts/open.jl
    julia --startup-file=no --project=. scripts/open.jl guide

Run one command at a time for the [experiment](OneBitHearing.jl) or [tutorial](HearingGuide.jl). Keep the terminal open. If the browser does not open, use the local session link printed by Pluto. Stop with Ctrl+C. The launcher disables writing to the original notebooks.

On Windows with the default Julia installation, PowerShell can run the experiment without changing PATH.

    & "$env:LOCALAPPDATA\Programs\Julia-1.13.5\bin\julia.exe" --startup-file=no --project=. scripts/open.jl

[Start Lab.cmd](Start%20Lab.cmd) opens the existing [Welcome.jl](Welcome.jl) installation check via [.setup/start.jl](.setup/start.jl). Move the wave-count slider and check that the graph changes and the WAV file loads. The [Russian guide to setup](README.ru.md) also explains how to share the environment with a new notebook.

## Reproduce from a fresh clone

    git clone --branch main --single-branch https://github.com/Serouce/machine-perception-lab.git
    cd machine-perception-lab
    julia --startup-file=no --project=. -e 'using Pkg; Pkg.instantiate()'
    julia --startup-file=no --project=. test/runtests.jl
    julia --startup-file=no --project=. scripts/run_001.jl results/001/replay-a
    julia --startup-file=no --project=. scripts/run_001.jl results/001/replay-b
    julia --startup-file=no --project=. scripts/verify_001.jl results/001/run-01 results/001/run-02 results/001/replay-a results/001/replay-b
    julia --startup-file=no --project=. scripts/analyze_001.jl
    julia --startup-file=no --project=. scripts/export_001.jl

Choose unused output names for any further runs. Expect 71 passing tests, 1,728 distinct keys per run and matching decisions for every key. The last two commands compare the regenerated SVG and HTML with the published files. Pass a new output path to save a separate copy. To check just the tables, hashes and counts, use Julia's standard library.

    julia --project=. scripts/recount_001.jl results/001/run-01 results/001/run-02

[Estimator](src/OneBitHearing.jl) · [Independent implementation](test/reference.jl) · [Execution log](specs/001-one-bit-hearing/ExecPlan.md) · [Forecast](results/001/PREDICTION.md) · [Literature review](docs/LITERATURE.ru.md).

The [next research question](specs/002-next/SPEC.md) and its [proposed plan](specs/002-next/ExecPlan.md) are drafts for discussion. No second experiment has been run.

## Data and attribution

Bill Gardner and Keith Martin, [HRTF Measurements of a KEMAR Dummy-Head Microphone](https://sound.media.mit.edu/resources/KEMAR.html), MIT Media Lab, 1994. © 1994 MIT Media Laboratory. The clone includes exactly 18 original mono WAV files under `data/KEMAR/full/elev0`. L and R indicate ears. Positive angles point right. See [data terms and full-set download](THIRD_PARTY_NOTICES.md).
