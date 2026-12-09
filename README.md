<p align="center"><img src="images/04-system.webp" alt="quickshell-cockpit: the System tab of a laptop control panel, with chip temperature, per-core load, NVMe health, memory and top processes" width="100%"></p>

**If you decide**
- This is a control panel for a Linux laptop that opens over your desktop with one key: battery, power draw, network, memory, graphics and local AI models on one screen.
- It is free (MIT). It is a design and code you can learn from or adapt, not an installer: part of the data comes from small helper scripts that are only partly included (see [Data sources](#data-sources)).
- I use it every day on a Lenovo Yoga Slim 7 with niri. I would take the components and the demo mode, and write the data scripts for my own machine.

**If you build**: it is Quickshell/QML. The window is a Cockpit with a tab rail on the left; each tab is one QML file that polls shell commands every few seconds, only while it is visible. A built-in demo mode renders every tab from sample files, so you can see and change the design without the real hardware.

> All screenshots on this page use sample data from [`fixtures/`](fixtures/): the network, hostnames, processes and numbers are invented. The interface text is in Spanish, because it is the author's language; every label is a plain string in the QML.

## Tabs

| Tab | What it shows | Where the data comes from |
|---|---|---|
| Energy | Battery level, health, cycles, charge limit; hours left at 3 to 20 W and at your current draw; where the watts go (cores, graphics, memory, rest of the laptop); a "keep awake" timer and lid behaviour | `sysfs` battery files, plus helpers for the power breakdown |
| Network | Wi-Fi or cable, signal, IP, router, DNS; live download and upload for the last minute; a row of dots for the hosts you list | `nmcli`, `ip`, `ping`, `/sys/class/net` |
| LLM Local | Which language models are loaded and where (NPU or GPU), live NPU use and frequency, model picker, a box to ask the local model | helper scripts of the local AI stack (not included) |
| System | Chip temperature and load per core, memory on the package, NVMe slot with wear and temperature, power gauge, fan, top processes, displays, health summary | `/proc`, `sysfs`, `niri msg`, helpers |
| Graphics | Integrated GPU: use, frequency, the engines (3D, compute, video), who is using it | `yoga-grafica` (included) |
| Memory | What fills the RAM, stutter detector over 24 hours, memory pressure, swap, who uses the most | `yoga-memoria` (included) |
| Sessions | The `tmux` sessions on this machine and on SSH hosts you list, with a live preview and one click to attach | `yoga-panel-sesiones` (included), `tmux`, `ssh` |

## Screenshots

How to read them: bars and gauges are filled in proportion to their maximum; green is fine, amber is worth a look, red is a problem. Each tab has one headline chip at the top right with the conclusion.

![Energy tab](images/01-energy.webp)

**Energy.** The blue "Actual" row is your draw right now, placed among the reference rows; a longer bar means more hours on the battery. At 9.6 W with 45 Wh left the sample laptop lasts about 4 h 40. Reading in one line: the lower the watts, the longer the bar.

![Network tab](images/02-network.webp)

**Network.** The two curves are download (blue) and upload (purple) over the last minute on one shared scale. The dots at the bottom are ping checks to the hosts you configure; green answers, red does not.

![System tab](images/04-system.webp)

**System.** The squares are cores: one block per core, lit by how busy its threads are, grouped into big and compact cores with the current frequency. The line next to the temperature is the last minute of temperature.

![Graphics tab](images/05-graphics.webp)

**Graphics.** The big number is the share of time the GPU is busy. The frequency bar shows the current clock between its floor and its cap. The engine bars say what kind of work it is doing.

![Memory tab](images/06-memory.webp)

**Memory.** The top bar splits RAM into what programs hold, what the system holds, cache (free for the taking) and truly free. Cache is not a problem: the number to watch is "available". The strip at the top shows, hour by hour, the stalls of 200 ms or more that a small detector service recorded: amber means some, red means one of 500 ms or more. Without that service the card stays empty.

![LLM Local tab](images/03-local-llm.webp)

**LLM Local.** One line per loaded model with where it lives and how much memory it holds; the ring is NPU use now. Reading: if memory use is high and NPU use is flat, a model is loaded but idle.

![Sessions tab](images/07-sessions.webp)

**Sessions.** The most recent session is on top. Selecting one shows the last lines it printed; "Entrar" opens a terminal attached to it. A host that does not answer shows in amber instead of hiding.

## Requirements

- [Quickshell](https://quickshell.org) (developed on 0.3.2) and Qt 6 (6.11), on a Wayland compositor with layer-shell. It is built for [niri](https://github.com/YaLTeR/niri); nothing in the QML is niri-specific except the `niri msg outputs` call in the System tab.
- The font *Material Symbols Rounded* (for the icons).
- `python3`, `tmux`, `kitty` (the buttons that open a terminal), `nmcli`.
- Tested on Fedora 45 with a Lenovo Yoga Slim 7 (Core Ultra 7 258V, Lunar Lake). The Energy tab uses the Lenovo `ideapad_acpi` charge-limit switch and the System tab reads Intel GPU and Lenovo fan sensors; on other hardware those rows stay empty ("·"), the rest works.

## Install

```sh
git clone https://github.com/JesusGonzalezAI/quickshell-cockpit
cd quickshell-cockpit
mkdir -p ~/.config/quickshell ~/.local/bin
cp -r cockpit ~/.config/quickshell/cockpit
cp bin/* ~/.local/bin/
qs -c cockpit -d
```

Toggle it from your compositor. In niri, inside `binds { }`:

```kdl
Mod+K { spawn "qs" "-c" "cockpit" "ipc" "call" "panel" "alternar"; }
```

IPC calls: `abrir`, `cerrar`, `alternar`, `seccion <energia|red|funciones|sistema|grafica|memoria|sesiones>`.

Options (environment variables of the `qs` process):

| Variable | Meaning |
|---|---|
| `COCKPIT_HOSTS` | Hosts for the Network dots, `name=address,name=address` (names without spaces) |
| `COCKPIT_SESSION_HOSTS` | SSH hosts whose `tmux` sessions the Sessions tab lists, space separated; this machine is always `local` |
| `COCKPIT_THEME` | Path to a Material colour JSON (`{"colors":{"dark":{...}}}`, as written by DMS/matugen); without it a fixed navy palette is used |

## Demo mode

Render every tab to a PNG with sample data and no real machine behind it:

```sh
COCKPIT_FIXTURES=$PWD/fixtures COCKPIT_THEME=/nonexistent COCKPIT_OUT=/tmp/shots \
COCKPIT_TABS=energia,red,sistema COCKPIT_H=1100 QT_QPA_PLATFORM=offscreen qs -p demo.qml
```

Each tab is shown for 9 seconds so the sparklines fill, then saved as `<tab>.png` in `COCKPIT_OUT`. `COCKPIT_H` is the window height in pixels. With `COCKPIT_FIXTURES` set, every poller reads `fixtures/<name>` instead of running its command; files marked executable are run, so counters can move. The same files are the exact format each tab expects, so they double as the data contract. Set `COCKPIT_CAPTURE=<dir>` on a real machine to record what each command prints, to build your own fixtures.

## Data sources

Everything is polled with `Lector.qml`: one shell command, one output, one parser per tab. Where the command is a plain Linux one (`ip`, `nmcli`, `cat /sys/...`) it works as is. The rest are helper scripts called by name from `~/.local/bin`:

| Helper | Included | Used by |
|---|---|---|
| `yoga-grafica`, `yoga-memoria`, `yoga-procesos`, `yoga-panel-disco`, `yoga-panel-sesiones` | yes, in `bin/` | Graphics, Memory, System, Sessions |
| a root daemon that reads Intel RAPL power and writes `/run/cpustat/*` | no | Energy, System |
| a service that records desktop stalls to a log | no | Memory (the stutter card) |
| `yoga-control`, `yoga-salud`, battery history | no | Energy, System |
| `yoga-panel-modelos-llm`, `yoga-panel-npu-uso`, `yoga-npu-motor`, `yoga` (chat, benchmark, power-off) | no | LLM Local |

Without a helper the tab still draws; the affected numbers show "·" or stay at zero. The files in `fixtures/` show exactly what each missing helper has to print.

## The local AI that acts as the laptop's Copilot

The laptop also runs its own Copilot: select an area of the screen and ask to explain, summarize, translate or copy its text; rewrite what you copied in a tone you pick; dictate into any window; generate images from a sentence. It runs on the laptop's NPU and GPU when travelling, and on larger machines at home when they are reachable. It depends on those home services and on scripts written for them, so it is not published here; the LLM Local tab above is its window into the laptop side.

## Not included

Seven tabs of the original panel are left out because they depend on the author's home network or personal data: AI assistant settings, image generation, servers, backups, file indexer, a widget preview and a personal one. The overlay shell here (`cockpit/shell.qml`) is a trimmed version of the original window code.

## License

MIT, see [LICENSE](LICENSE).
