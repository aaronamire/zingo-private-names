# Clean clone, built and run exactly as the README says

Sat 19 Dec 2026, 05:45 to 06:30 UTC, on our dev machine (Arch Linux, 4 cores, 8 GB RAM), in a new empty folder. The Cargo download cache was warm, so a first build elsewhere takes longer.

| Step | Result | Time |
|---|---|---|
| `git clone --recurse-submodules https://github.com/aaronamire/zingo-private-names` | ok; zingo-pc at `fe82aa76`, zingolib at `1e6b01c55` | 4 min 20 s (zingolib's history is large) |
| `yarn setup` | ok | 3 min 11 s |
| `yarn neon` | ok; native addon built from `aaronamire/zingolib@1e6b01c5` (git dependency, no local path) | 12 min 48 s |
| `yarn mixnet` | ok; nym-proxy built from the same commit, read from `Cargo.lock`, staged at `resources/nym-proxy` | 19 min 47 s |
| `yarn start` | ok; dev server compiled, the window opened and loaded wallets (none in a new profile: it opens on Add wallet) | about 1 min |

Then the same clean build, with our testnet wallet's profile: mixnet ready after 40 s, and the running proxy was the clean folder's own `resources/nym-proxy`. The testnet list downloaded over Nym (`[zns] test: ready 12 names 3744 bytes`), `privatenamestest` resolved, and mainnet `101` resolved.

Headless note: on a Wayland desktop with no display, Electron tries Wayland and exits. Setting `ELECTRON_OZONE_PLATFORM_HINT=x11` (or passing `--ozone-platform=x11`) fixes it. On a normal desktop session this doesn't arise.

## The AppImage

GitHub Actions built a Linux AppImage from zingo-pc `45c3957a` (`fe82aa76` plus two CI-only commits) with `yarn dist:linux`: workflow `zns-appimage.yml`, run 50450180354, 263 MB, SHA-256 `c56c6a47893bc8e9d3a10ef9afce385e748aa005eda8c81486fa126a1cfe3482`. Run here with our testnet profile: packaged app (`app.asar`), its bundled nym-proxy, mixnet ready after 40 s, the list downloaded over Nym (12 names), `amsterdam` resolved. Attached to the release `linux-appimage-2026-12-19`.
