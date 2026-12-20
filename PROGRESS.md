# PROGRESS

A new session must be able to continue from this file alone. Read `CLAUDE.md` first.

## Current phase

**After the opening: three additions, each on a branch first, merged only once tested.** Feature freeze Sun 20 Dec 04:00 UTC (09:00 Astana). Every commit after 06:00 UTC 19 Dec must be listed in README "Work after the opening".

Last update: Sat 19 Dec 2026, ~09:45 UTC.

Since the opening (19 Dec, after 06:00 UTC):
- **Server identity check** (zingo-pc `11607032`, `1bb9e0f9`, merged into `feat/zns-over-mixnet`): a second fixed request, `status`, beside every list download. The list is used only if the server reports the SDK's published viewing key and treasury and is synced. A "not synced" answer gets one retry of both requests after 4 s (servers report not-synced briefly between blocks: seen live 1 in 9). 53 directory tests. Live in the app: 13 then 14 names, status 808 B and list ~4 KB side by side in ~3.5 s. `evidence/identity-check.md`.
- **Get a name** (zingo-pc `ce1599d3`, `1bb9e0f9`, merged): Receive > Get a name. Free/taken from the local list (typing sends nothing), price from the mint's table (`zns-mint` `pricing.rs`) at Zingo's Nym-fetched ZEC price +2% (on testnet the modal asks the price itself: Zingo keeps none there), then Send is filled with treasury + amount + `ZNS:claim:<term>:<name>:<ua>` after a recheck on a list under 60 s old. 25 + 11 tests. **Paid live** at 10:36 UTC from the Track B build: `privatenamesdemo.zec`, txid `1182dd76…91bbea06`, the mint's "Thanks for claiming" memo came back, and the name resolved from the next list. Earlier "stuck at Sending it through NYM" runs were the unseen "Authorize transaction?" dialog (gotcha below), not Nym; I misread them at first. `evidence/claim-name.md`. Wallet now about 0.0627 TAZ.
- **Track B** (phase 6), **done and live**: zingolib `aaronamire/zingolib@029e3ca8` (branch `feat/zns-post-nym4` on `a71bd053d`): `NetworkAccess::post_json` + `LightClient::mixnet_access`; fmt/clippy clean, tests pass, live POSTs through Nym. Zingo PC `aaronamire/zingo-pc@d9aa73f2` (branch `feat/zns-over-nym4` from upstream `dev` `c784cc43`, worktree `/home/xan/dev/zingo-pc-nym4`): 916 JS tests pass, tsc clean, addon built, live on testnet (names, mixnet off, lock test, the claim). `evidence/track-b.md`. dupes-gate passes (worktree `/home/xan/dev/zingolib-nym4`). Not done there: capture, timing series. To run it: `yarn react-start` in the worktree, then electron with `HOME`/`XDG_DATA_HOME`/`XDG_CONFIG_HOME` pointed at the scratchpad `nym4home` (a copy of the wallet and of `~/.config/Zingo PC`), DevTools port 9223. Move `src/native.node` out before running Jest there (587 MB breaks Jest).
- **Two copies of the testnet wallet** now exist (the original and the Track B sandbox copy). Same seed, so both are correct after a sync; just don't send from both at once.
- **Demo video recorded** (19 Dec, 11:05 to 11:25 UTC): `/home/xan/Videos/private-names-for-zingo-demo.mp4` (2:56, 1080p, captions burned in, no voice) and `.srt` beside it. Not in git. Scenes, all live on testnet: stock Zingo (a300dab3 JS) typing `almatymeetup` opens a direct connection to `light.zcash.me`; ours opens none (list refresh only to the local Nym proxy); paying the name (txid `82df96f7…1ea93879`, `evidence/payment.md`); History with the ZNS label, "+1", "not proof of identity", contact wins; Get a name up to Send filled (not bought); mixnet off refuses; tests (53 directory, 570 in the name screens). The right panel is a rootless connection monitor (`ss`), because tshark needs root. Waits are cut and labelled. Tools to re-shoot: `/home/xan/Videos/private-names-video-tools/` (scene scripts drive the app over DevTools on Xvfb :120 at 1350x700).
- Fixed: prettier had reformatted upstream lines of `electron.js`, which broke `nativeIpc.test.ts` in CI (`b741cf62`). Don't run prettier --write on `public/electron.js`.
- **Don't edit files under `zingo-pc/public` while the dev app is sending**: the dev server reloads the window.
- Docs: README (challenge-ideas table, new rows, "Work after the opening"), HOW-IT-WORKS sections 6 and 7, DEMO (Get a name scene), UPSTREAM-PR (now targets zingolib `dev` with the Track B commit).

Added on 19 Dec (before the opening unless marked):
- Live "name moved" test with a testnet name we registered (`evidence/name-moved.md`).
- Lock test re-run on the final build (`evidence/lock-test.txt`).
- Per-chain background refresh (zingo-pc `fe82aa76`), from a self-review of the Electron changes. The review found nothing else: hardcoded hosts, mixnet-ready gate, no clearnet path, native POST not in the preload allowlist, fixed size limit.
- Clean clone: every README step in a fresh folder, then `yarn start`, then names over Nym with the clean build's own nym-proxy (`evidence/clean-clone.md`).
- **AppImage:** built by CI (`zns-appimage.yml`, start it by pushing a tag `private-names-appimage-N` to the zingo-pc fork), tested here, attached to the submission repo's pre-release `linux-appimage-2026-12-19`.
- `DEMO.md`: the video script.
- Full JS suite 181 suites / 2,233 tests; Rust 10 + 166 (`evidence/`).

Done since the previous update (all evidence in `evidence/`):
- **Payment (phase 3 live):** coins came from the Valar faucet (0.125 TAZ, txid `fe0c3230…2b6f`). fauzec never paid: its node was ~8,800 blocks behind the chain tip, so its transactions expired. Paid contact "Amsterdam (amsterdam.zec)" 0.001 TAZ over Nym, with a fresh list checked before paying. txid `7d55fe900e36919f525a74fbd172fd824e551c92ac5cc5513ee2f3b4560bb04f`, block 4,760,003. `evidence/payment.md`.
  - Gotcha for headless runs: Zingo asks "Authorize transaction?" in a native dialog (`guardedSpend` → `confirmPresence`, falling back to `dialog.showMessageBox` because the polkit action is missing in dev). On Xvfb nobody sees it, so the send waits forever at "Sending it through NYM". Screenshot the display with `xwd -display :103` and click Authorize (scratchpad `xclick.py`).
- **History (phase 4 live):** the contact label wins; without the contact the row reads `ZNS: amsterdam.zec · utest15w…puv3vty7`; the drawer says "not proof of identity"; search finds the payment by name. Screenshots are in `evidence/screens/`.
- **Mainnet through the app:** 439 names, 140,500 bytes in 6.7 s, 0 records skipped.
- **Capture:** stock app 3 DNS questions and 3 TLS connections to `light.zcash.me`; ours 0 of 68,129 off-loopback packets. `evidence/capture.md`.
- **Timing series 4:** 7 of 8 downloads succeeded, testnet median 2.4 s, mainnet median 5.0 s. The one failure exposed that the fallback mainnet endpoint was never tried, now fixed (`8ea69181`).
- **Regression found and fixed:** our POST refactor had resolved the mixnet route before the URL and timeout refusals, which broke two existing zingolib tests (they were never run before). Fixed in zingolib `1e6b01c5` (`FetchRequest::check`), plus POST refusal tests. 166 of 166 zingolib mixnet tests pass (1 ignored).
- **i18n:** the 7 name failure texts are now in all 5 languages (`znsfailure.*`), with a test. **ru, es, pt and tr were machine-written: Nuralikhan should check ru.**
- **CI:** both forks run checks on every push to `feat/zns-over-mixnet` (badges in the README). zingo-pc has an in-fork draft PR #1 (our own fork, not upstream) so upstream's own CI runs too.
- **Upstream PR draft:** `UPSTREAM-PR.md`. Opening it is for Aaron.
- **Full live re-test with the final build** (addon rebuilt from `aaronamire/zingolib@1e6b01c5`, 19 Dec ~05:00 UTC): lists on both networks, mixnet off, translated texts, and a **second payment, this time by typing the name**: txid `b4b47eee…3138a6`, block 4,761,276. `evidence/payment.md`.
- **Live "name moved" test** (19 Dec 05:24 to 05:36 UTC): claimed `privatenamestest` on testnet (0.03 TAZ), saved it as a contact, moved it to a second address of ours (update request, mint's one-time code by memo, code sent back), then started a payment to the old address: the confirm dialog said "privatenamestest.zec points to a new address". Cancelled. `evidence/name-moved.md`. Wallet has about 0.089 TAZ left. The two addresses and the code are only in the scratchpad, never in the repo.
- **Demo risk (stock Zingo):** "auto" server mode can pick a stale testnet server (`zcash.mysideoftheweb.com:19067` was ~7,800 blocks behind). Sync stops and "Available" shows 0. Before recording, set Settings > Server > List > `testnet.zec.rocks:443`.

## Submission day (Sun 20 Dec 2026, from 14:25 UTC)

Plan: `NEXT-PLAN.md` (local, git-excluded). Voiceover script for Nuralikhan: `VOICEOVER.md` (local); mix with `~/Videos/private-names-video-tools/add-voice.sh <recording>`.
- Rules page read (buildz.cash): the video goes in the Telegram Submission topic first; the form wants that post's link, a repo judges can open, and the full commit hash; narration expected; two forms (challenge + category) with the same repo, hash and video; no changes after 23:59 Astana (18:59 UTC).
- **AppImage rebuilt** from the submitted zingo-pc `b741cf62` (tag `private-names-appimage-2`, run 50637566252), tested with a copy of the testnet profile (names over Nym, Get a name, mixnet off), released as `linux-appimage-2026-12-20`; the 19 Dec release is marked superseded. `evidence/clean-clone.md`.
  - Test gotcha: with `APPIMAGE_EXTRACT_AND_RUN=1`, killing one instance deletes the shared extraction folder under a second one (its nym-proxy shows `(deleted)`). Run one instance at a time. `--remote-debugging-port` did not open with `--user-data-dir`; drove the UI with XTest clicks instead.
  - Cosmetic, not fixed (after freeze): Get a name's price text wraps in a narrow column.
- README: template labels, CI test counts for the submitted commit (183 suites / 2,280 tests in upstream CI), new AppImage, video link last.

## Workspace

| Path | What |
|---|---|
| `/home/xan/dev/zcash` | submission repo (`zingo-private-names`), git `main`, not pushed yet |
| `zingo-pc/` | fork `aaronamire/zingo-pc`, branch `feat/zns-over-mixnet` from `a300dab3` |
| `zingolib/` | fork `aaronamire/zingolib`, branch `feat/zns-over-mixnet` from `1b088d2c` (partial clone, `--filter=blob:none`) |
| `evidence/fixtures/` | real `resolve {}` replies, mainnet and testnet, 18 Dec |
| `env.sh` | `source` it first. Puts Node 22, rustup cargo and yarn on PATH |

GitHub account: `aaronamire` (gh shows the old handle `amirewontmiss`; the API login is `aaronamire`).

Tooling, all under the user's home, no root changes:
- rustup in `~/.cargo/bin`, toolchains 1.99.0 (zingolib pin) and stable. Arch's system cargo is 1.97 and ignores `rust-toolchain.toml`, so always `source env.sh`.
- Node 22.24.0 in `~/.local/node22`. **Node 26 (system) fails `yarn setup`**: `@lavamoat/allow-scripts` requires ^20.19, ^22.5.1 or ^24.
- yarn 1.22.22 in `~/.local/npm/bin` (npm prefix set to `~/.local/npm`).
- Machine: 4 cores, 7 GB RAM. Builds use `CARGO_BUILD_JOBS=3` to stay clear of OOM.
- tshark is missing. It's needed for the capture evidence in phase 5. Installing it needs root (`pacman -S wireshark-cli`): ask Aaron.

## Phase 0 results: GO

| Check | Result |
|---|---|
| Competing work | **Pass.** Searched 18 Dec. Only open Zingo PC PR is #531 (Nym 4). Nothing in zingolib touches ZNS or mixnet POST |
| Build Zingo PC | **Pass**, with our changes and the local zingolib patch (one build instead of two on this small machine). First native build about 25 min, incremental about 3 to 8 min. `nym-proxy` build 21 min |
| Testnet wallet with mixnet | **Pass.** "Wallet 1" created through the real UI (Add wallet > Testnet). Mixnet ready about 30 to 60 s after launch. Synced to tip 4,759,300 (testnet). Server branch id `42e13092` |
| SOCKS5 address | **Pass.** Main logs `socks5_addr` in `mixnet:get-status`, e.g. `127.0.0.1:46425`. It changes on every launch |
| 3 POSTs over Nym (curl) | **Pass, 3/3.** Testnet 3,453 bytes in 4.5 s, 6.4 s, 11.8 s. Mainnet 140,500 bytes in 13.6 s. `evidence/phase0/` |
| ZNS reply format | Confirmed: `result` is an array of `{name,address,txid,height,last_action,expires_at}`, `expires_at` a string |

## Live results (app, testnet wallet, real Nym)

- **Forward lookup through the real path** (renderer IPC > main > `mixnet_post_json` > zingolib > Nym): `amsterdam` resolved to `utest15wkva8zq…`. The first call took 6.9 s (the download). The next lookup was answered locally in 0 ms. Reverse lookup returned `almatymeetup, almatyvoter` for their shared address, with no request.
- **Background warm-up**: once the mixnet is ready, main loads the list without anyone typing (2.6 s and 4.7 s on two launches).
- **Mixnet off** (`evidence/mixnet-off.txt`): every lookup answers `mixnet-off`, history labels are empty, downloads attempted unchanged (3 before, 3 after).
- **Mixnet died by itself** during a series (the wallet's own indexer link failed with TLS EOF): lookups answered `mixnet-not-ready` and no fallback happened. The app reconnected on its own.
- **Lock** (`evidence/lock-test.txt`): during our POST, `save_wallet_file` (exclusive lock) returned in 129 ms while the download was still running. During the existing `mixnet_fetch` GET it took 1,194 ms and finished only after the GET did.
- **Timing**, testnet list (3,453 bytes):
  - Before the connect fix: 3/10 ok (2.6 s, 3.0 s, 14.7 s, 19.9 s). All 7 failures were the 10 s connect timeout (`FETCH_CONNECT_TIMEOUT`). `evidence/timing-before-connect-fix.jsonl`
  - After the fix: 6 ok of 9 (downloads of 2.8 s, 11.6 s, 12.9 s, 14.3 s, 17.5 s, 34.1 s), 1 hit the 30 s deadline, 2 were refused while the mixnet was down. `evidence/timing-after-connect-fix-series1.jsonl`
  - **Nym from this machine is slow and uneven.** A typed name normally finds the list already loaded (background refresh), so the user rarely waits. A cold start can take 5 to 35 s, during which the UI says "Loading names privately...".

### Facts read from zns-resolver `b5a1ccb` (src/jsonrpc/service.rs)
- `resolve` with no query (`params:{}`) returns every name, sorted, unpaginated. Adding `limit`/`offset` to it is `-32602`, so every client sends the same request.
- A name query over 32 characters answers `null` (`MAX_RESOLVED_NAME_LEN`). The mint accepts 1 to 63 `[a-z0-9]`.
- By-name lookup and the full list read the same table, so the local answer matches the server's.
- `list_names` pages are `{items,total,limit,offset}`, max 500 per page. Implemented as the `-32008` fallback.

### Corrections to CLAUDE.md
- Names over 32 characters really exist: 17 on mainnet (`0x…`, `t1…`, `tex1…` squats) and 1 on testnet. Issue 12 is needed and done.
- 24 mainnet addresses carry more than one name, and one on testnet (`almatymeetup`, `almatyvoter`). The "first alphabetically plus a count" rule is needed and done.
- The app's input rule is `^[a-z0-9]{1,62}$` (renderer and old main handler), not 63. Kept at 62 for input. Records up to 63 are accepted into the list.
- Node 22 is required, not just recommended (see Tooling).

## Network capture (done, `evidence/capture.md`)

tshark on all interfaces, same wallet, mixnet ready, same scripted steps (type `amsterdam`, a pre-payment lookup that forces a download, type `almatymeetup`).
- **Stock** (`a300dab3` JS + `zcashname-sdk` 0.12.0): 3 lookups = 3 DNS questions + 3 TLS connections to `light.zcash.me`, off the machine.
- **Ours**: 0 DNS questions for ZNS hosts, 0 of 68,129 off-loopback packets mention a ZNS host or a typed name. `light.zcash.me` appears only on loopback, as the SOCKS5 CONNECT to `nym-proxy`.
- How the stock app was run: a worktree at `/home/xan/dev/zingo-pc-stock` (outside the repos) with our `node_modules`, native addon and nym-proxy symlinked, and `zcashname-sdk@0.12.0` installed in its `public/node_modules`. Launch: `launch-stock.sh` in the scratchpad, after `yarn react-start` in that worktree. Only one app at a time (both use :3000 and :9222).
- The raw pcaps hold the whole machine's traffic, so they stay out of the repo.
- tshark needs `sudo` (installed: `wireshark-cli`). The capture streams to stdout, because root can't write into the scratchpad.

## Startup migration fix (phase 3, done)

`AddressbookImpl.resolveStoredZnsAliasesWhenNamesLoad` (zingo-pc `8247ef0e`): contacts stored as a name are migrated to the address at startup. Nym is never ready at startup, so the old one-shot try always failed with our change. Now it retries every 30 s, up to 10 times, while names are unavailable. 4 new tests. Live: a contact stored as `amsterdam.zec` migrated 30 s after start. The dev address book (`~/.config/Zingo PC/AddressBook.json`, created by our dev runs) now holds that contact, "Amsterdam (amsterdam.zec)", which is also what phase 3 should pay.

## Commits (pushed to our forks)

- zingolib `feat/zns-over-mixnet`: `9c9d3f00a` POST over the mixnet, `57335e9f3` POST connect uses the whole deadline, `1e6b01c55` refusals before the route again, POST refusal tests, rustfmt, fork CI.
- zingo-pc after the payment: `8ea69181` endpoint time share + prettier, `f1ab5457` **pin to `aaronamire/zingolib@1e6b01c5`**, fork CI, `d0e9f917` i18n of the failure texts, `deed9059` CI fix.
- zingo-pc `feat/zns-over-mixnet` (after `mvp`: `8247ef0e` startup migration retry): `42039af2` the feature, `78a21e18` error detail in state, `cf650f87` retry backoff and failure stats, `5bb13757` **zingolib pinned to `aaronamire/zingolib@57335e9f`** (no path patch; `cargo metadata --locked` resolves against the public fork).
- Tag `mvp`: zingo-pc `5bb13757`, zingolib `57335e9f`. Submission repo `aaronamire/zingo-private-names` (private) points its submodules at them.
- To develop zingolib again: copy the `[patch]` block back into `zingo-pc/native/Cargo.toml` (saved in the scratchpad as `Cargo.toml.devpatch`, and written out in CLAUDE.md section 7), and re-pin before the next tag.

## What was written, part by part

### zingolib, branch `feat/zns-over-mixnet`
- `crates/netutils/src/socks5_fetch.rs`: `GetRequest` became `HttpRequest` with `json_body: Option<&str>`. POST sets `content-type: application/json` and `redirect::Policy::none()`. GET is unchanged. New `ConduitDial::post_json_response`, sharing one private `response()` with `fetch_response`.
  **Tests pass (10/10)**: `cargo test -p zl-netutils --features socks5-fetch --lib socks5_fetch`. New ones: POST carries body and header, GET stays bodyless, POST does not follow a 307, POST over the limit refused. Mutation check: removing the redirect policy makes the redirect test fail.
- `crates/zingolib/src/mixnet/fetch.rs`: `fetch_url` takes a `FetchRequest { url, json_body, timeout, connect_timeout, body_limit }`. GET keeps the 10 s connect bound, POST uses its whole deadline (measured fix). New `POST_BODY_LIMIT_MAX` = 4 MiB and error `BodyLimitTooLarge`.
- `crates/zingolib/src/lightclient/mixnet.rs`: `LightClient::mixnet_poster()` returns an owned `MixnetPoster { pools: Arc<Pools>, session: MixnetConduit }`. `MixnetPoster::post_json(url, body, timeout, limit)`. `fetch_over_mixnet` now goes through the same path (one copy of the https-443 and zero-timeout refusals).

### zingo-pc, branch `feat/zns-over-mixnet`
- `native/src/lib.rs`: `mixnet_post_json(url, body, timeoutMs)`. Read lock held only for `mixnet_poster()`, request runs after it is released (inside `with_panic_guard(AssertUnwindSafe(..))`, because `Pools` holds an `UnsafeCell`). Exported, declared in `src/native.node.d.ts`, **not** in the preload allowlist.
- `native/Cargo.toml`: DEV path patch to `../../zingolib`. **Remove before submission.**
- `public/znsDirectory.js`: the directory (section 5.1). Fixed body, validation, atomic swap, one download per chain, endpoint fallover, `-32008` paging, generation guard so `clear()` drops an in-flight download.
- `public/electron.js`: `zcashname-sdk` no longer used. `mixnetPost` refuses any URL but the hardcoded ZNS endpoints, refuses with `mixnet-off` / `mixnet-not-ready` from main's own mixnet state, then calls native. IPC `zns:resolve(name, chain, {beforePayment})`, `zns:reverse`, `zns:state`, `zns:warm`. `mixnet:disable` clears the lists. Background refresh retries a failed download after 15 s, doubling up to 3 min. `zns:state` returns every recent download (time, ok, bytes), never a name.
- `src/rpc/rpc.ts`: the 5 s mixnet poll calls `zns:warm` while ready. Main refreshes every 3 min plus 0 to 90 s of jitter.
- `src/utils/zns.ts`: no renderer cache (main's list is the cache). New reasons and `ZNS_FAILURE_TEXT` (section 5.2 texts), `isZnsUnavailable`, `reverseZnsNames`, `znsHistoryLabel`.
- `NameResult.tsx` shows the text for each reason. `Addressbook.tsx` likewise.
- `recheckZnsContacts.ts`: asks with `beforePayment` (list under 60 s, else a refresh with a 30 s limit), and its own timeout is now 32 s. Only `not-found` from a loaded list blocks a payment.
- History: `useZnsNames` hook, `TransferRow` shows `ZNS: name.zec +N · u1abc…xyz` for sends with no contact, `TransferDrawer` lists all names with "not proof of identity". ZNS names are in the history search.

## Tests

- JS: `CI=true node scripts/test.js --watchAll=false <paths>`. Run before it: `node scripts/generate-swapkit-secrets.js` once (it writes a placeholder; suites importing the swap service fail without it).
  - `src/utils/znsDirectory.test.js` 39 tests, including the privacy test (every body byte-for-byte fixed, no name in any URL or body), no `zcashname-sdk` import anywhere in `public/` or `src/`, renderer cannot reach `mixnet_post_json`, global `fetch` never called.
  - All suites under `src/components/send`, `src/components/addressBook`, `src/components/history`, `src/utils/zns*`: **pass** (372 + 170 tests in the last runs). Two old tests were updated for the new reason texts. New: `useZnsNames.test.tsx`, TransferRow ZNS label and contact-wins test.
  - **Full suite: 180 suites, 2,220 tests, all pass** (`--maxWorkers=2`). `evidence/jest-full-run.txt`.
- Rust: `cargo test -p zl-netutils --features socks5-fetch --lib socks5_fetch` 10/10. `cargo test -p zingolib --features nym --lib mixnet::fetch` 5/5. `evidence/rust-tests.txt`.

## What is broken / not done
- Faucets: fauzec.com was stale on 18 Dec (see above). Valar (`POST https://faucet.testnet.valargroup.dev/api/claim {"address"}`) has no captcha and pays 0.125 TAZ per IP per 24 h. Wallet 1 has about 0.124 TAZ left.
- Clean clone: `git clone --recursive` of the submission repo, then `cargo build --release --locked` of `zingo-pc/native` **passes** against `aaronamire/zingolib@57335e9f` (18 Dec, reusing the compiled third-party crates). `yarn setup` and `yarn mixnet` were not re-run from that clone. They are unchanged from the dev checkout, where both pass.
- **Nym from this machine has been unreliable.** From 15:41 UTC the tunnel carried nothing for any host while Zingo reported "ready", and Zingo's own restart did not help (see `evidence/timing.md`). Our side fails closed correctly. For the demo, run it on a machine where the price fetch works, or retry later. The plan's suggestion of a server outside mainland China still applies.
- The "View on zcashnames.com" button in `ToAddrBox.tsx` opens the explorer with the name in the URL, in the user's browser. It's a deliberate click, so it stays, and the README says so.
- The error classifier in zl-netutils reports a connect timeout as `timed-out(<request timeout>)` instead of the connect bound. It's cosmetic and pre-existing.

## How to run the app for testing (this machine)
- `source env.sh`, then in `zingo-pc`: `NODE_ENV=production BROWSER=none yarn react-start` (dev server on :3000, about 2.5 min to compile).
- Launch off-screen with DevTools: see the scratchpad script `launch-app.sh`. It is `xvfb-run ... electron . --ozone-platform=x11 --remote-debugging-port=9222 --user-data-dir=$HOME/.local/share/zingo-dev-testnet`, with `WAYLAND_DISPLAY` unset, or the window lands on the real desktop.
- Drive it by evaluating JS in the `http://localhost:3000` page target, e.g. `window.electronAPI.ipcRenderer.invoke("zns:state","test")`.
- The dev wallet file is in `~/.local/share/.zcash/testnet3/` (outside every repo). Never copy it into a repo.

## Decisions
- The submission repo stays **private** until submission. The forks are public, because GitHub forks of public repos always are. Before submitting, Aaron makes it public.
- Freshness values: typing 5 min, before payment 60 s with a 30 s refresh, history labels up to 15 min (display only, never decides where money goes), background refresh 3 min + jitter so a typed name rarely waits.
- History labels use the app's `.zec` suffix (as `nameQueryOf` does), not `.zcash`.
- The failure texts moved to i18n (`znsfailure.*`). The other strings in `NameResult.tsx` ("Looking it up…", "Not in your contacts") are stock Zingo and stay English, as upstream has them.
- Mainnet's two endpoints split the download time evenly (15 s each before a payment), so one slow endpoint can't block the other.

## Next step
1. At submission: bump submodules, run `scripts/verification-bundle.sh <tag>`, tag and release, list it under "Work after the opening".
2. Humans: video (`DEMO.md`), Russian text check, make the repo public (this also makes the AppImage public), submission form ×2, Telegram, upstream PR from `UPSTREAM-PR.md` if wanted.
3. `~/dev/clean-check` (the clean-clone folder) can be deleted.
