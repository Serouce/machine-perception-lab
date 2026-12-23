# Machine Perception Lab

## Однобитный слух

В PowerShell из корня проекта с установленными пакетами выполните

    & "$env:LOCALAPPDATA\Programs\Julia-1.13.5\bin\julia.exe" --startup-file=no --project=. -e 'using Pluto; Pluto.run(host="127.0.0.1", notebook=abspath("OneBitHearing.jl"), threads=2)'

Подвигайте ползунок, выберите сторону и откройте ответ. [Разбор серии](results/001/REPORT.md) содержит подсказки.

Для [учебника](HearingGuide.jl) в той же команде замените `OneBitHearing.jl` на `HearingGuide.jl`. Пройдите шесть разделов от колебания воздуха до ручной проверки пробы № 3.

## Проверка установки

Открой **Machine Perception Lab** через меню «Пуск» или дважды щёлкни **Start Lab.cmd** в этой папке. Оставь окно запуска открытым. Pluto откроет в браузере локальный блокнот **Welcome.jl**. Если браузер не открылся, перейди по ссылке из окна запуска. Ссылка действует в пределах текущего сеанса.

Подвинь ползунок «Число волн». График должен измениться. Под ним появится сообщение об успешном чтении WAV. Это проверка установки, эксперимент «Однобитный слух» ещё не запущен.

Чтобы остановить Pluto, в окне запуска нажми **Ctrl+C**. Если Windows попросит подтвердить завершение, подтверди его.

## Окружение

Julia 1.13.5 установлена в `%LOCALAPPDATA%\Programs\Julia-1.13.5`. Запуск использует её напрямую. Системный PATH менять не нужно. Пакеты лаборатории перечислены в `Project.toml`, точные версии закреплены в `Manifest.toml`. Кеш Julia находится в `%USERPROFILE%\.julia`.

Чтобы подключить это окружение к новому блокноту, сохрани его **в корне этой папки** и добавь следующую ячейку. У блокнотов, созданных через меню Pluto без этой ячейки, будет своё окружение.

    begin
        import Pkg
        Pkg.activate(@__DIR__)
        import PlutoUI, CairoMakie, DSP, WAV
    end

Чтобы открыть консоль Julia в этом окружении, запусти в PowerShell из папки проекта

    & "$env:LOCALAPPDATA\Programs\Julia-1.13.5\bin\julia.exe" --project=.

## Измерения MIT KEMAR

В клоне есть 18 исходных WAV в `data/KEMAR/full/elev0`, по два для каждого из девяти направлений EXP-001. Полный архив с 710 парами и описания MIT можно [получить отдельно](THIRD_PARTY_NOTICES.md). Буквы L и R обозначают левое и правое ухо. Угол 0° означает источник прямо перед головой, 90° — справа.

При использовании измерений указывай авторов. Bill Gardner и Keith Martin, [HRTF Measurements of a KEMAR Dummy-Head Microphone](https://sound.media.mit.edu/resources/KEMAR.html), MIT Media Lab, 1994. © 1994 MIT Media Laboratory.
