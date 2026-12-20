# Private Names for Zingo

[![zingo-pc checks](https://github.com/aaronamire/zingo-pc/actions/workflows/zns-private-names.yml/badge.svg?branch=feat/zns-over-mixnet)](https://github.com/aaronamire/zingo-pc/actions/workflows/zns-private-names.yml)
[![zingolib checks](https://github.com/aaronamire/zingolib/actions/workflows/zns-post-over-mixnet.yaml/badge.svg?branch=feat/zns-over-mixnet)](https://github.com/aaronamire/zingolib/actions/workflows/zns-post-over-mixnet.yaml)

Zcash Names lookups in the Zingo PC wallet that never tell the name server which name you are about to pay, or whom you paid.

**The problem.** Zingo PC sends payments through the Nym mixnet to hide your IP. But when you type a name like `alice`, stock Zingo asks the Zcash Names server `resolve {"query":"alice"}` straight from your IP, a moment before you pay. The server learns who is about to pay whom, and when.

**What this is.** POST over the Nym mixnet in zingolib (Zingo's mixnet code could only GET), and a name directory in Zingo PC that downloads the **whole public list** over Nym with one fixed request, then answers every lookup on your machine: typing a name, checking a contact before paying, naming payments in History. If the mixnet isn't ready, names say so. **There is no fallback to the normal internet.** Before trusting a list, the wallet checks that the server reports the published ZNS registry. And you can **claim a name from the wallet**: whether it's free is checked on your machine, so no server learns which name you wanted.

**Three results** (Zcash testnet, real Nym, all in [`evidence/`](evidence/)):

* **The leak is gone.** Same wallet, same three lookups. Stock Zingo PC: 3 DNS questions and 3 TLS connections to `light.zcash.me` from the machine. Ours: **0 of 68,129** captured packets off loopback mention a ZNS host or a name, and 0 of 96,540 again with the final build. ([capture.md](evidence/capture.md))
* **A real payment to a name.** A contact saved from `amsterdam.zec` was re-checked against a fresh list over Nym before paying, and the payment went out over Nym: txid `7d55fe90…560bb04f`, block 4,760,003. History then names it `ZNS: amsterdam.zec · utest15w…puv3vty7` from the local list, with no request. A second payment, made by typing the name, went through with the final build: txid `b4b47eee…3138a6`, block 4,761,276. ([payment.md](evidence/payment.md))
* **The wallet doesn't freeze.** Saving the wallet during our list download took 129 ms. During Zingo's existing mixnet GET it took 1,194 ms, because that GET holds the wallet lock for the whole request. ([lock-test.txt](evidence/lock-test.txt))

| Part | Status |
|---|---|
| POST over the mixnet (zl-netutils, zingolib), no redirects, 4 MiB limit | **done**, Rust tests |
| Native `mixnet_post_json`, wallet lock released before the request; not reachable from the renderer | **done**, measured live |
| Name directory: fixed request, local forward and reverse lookup, fail closed, testnet and mainnet | **done**, 53 tests incl. a byte-for-byte privacy test; live on both networks |
| Server identity: a second fixed request (`status`); the list is used only if the server reports the published viewing key and treasury and is synced | **done**, 11 tests; live on all three endpoints and in the app over Nym ([identity-check.md](evidence/identity-check.md)) |
| **Get a name**: claim a name from Receive. Availability from the local list, price from the mint's table at Zingo's Nym-fetched ZEC price, claim handed to Send as a normal payment with the mint's memo | **done**, 36 tests; live: `privatenamesdemo.zec` claimed (txid `1182dd76…91bbea06`), the mint confirmed by memo, and it resolved about two minutes after Confirm ([claim-name.md](evidence/claim-name.md)) |
| Re-check of saved contacts before paying (60 s freshness) | **done**, live payment; live "name moved" warning with a testnet name we registered and moved |
| Names in History, contact label first, "not proof of identity" | **done**, live screenshots |
| Old contacts saved as a name, migrated once Nym is ready | **done**, live |
| Port to Zingo's new in-wallet Nym client (Zingo PC `dev` since PR #531) | zingolib `NetworkAccess::post_json`: **done**, tests and live POSTs through Nym ([track-b.md](evidence/track-b.md)). Zingo PC on current `dev`: **done**, live on testnet: names, mixnet off, lock test, and a name claimed (branch `feat/zns-over-nym4`) |

## 1. Team

- **Name:** Aaron, Shanghai. **Role:** engineer: built and reviewed the code.
- **Name:** Nuralikhan, Astana. **Role:** product: README text, Russian copy, user testing, video, submission.

## 2. Project Description

**Problem: what it solves.** Zingo PC hides your IP when it sends a payment, by routing it through the Nym mixnet. But a moment earlier, when you type `alice`, the wallet asks the Zcash Names (ZNS) server `resolve {"query":"alice"}` directly from your IP. The server learns "this IP is about to pay alice", and when. That undoes much of what the mixnet is for. The obvious way to show names in payment history, asking the server "who owns this address?", would hand it your payment history.

**Who it is for.** Anyone who uses Zingo PC and Zcash Names, and expects the mixnet setting to cover the whole payment, not only the last step.

**How it works.**

1. The wallet downloads the **whole public name list** over the Nym mixnet with one request that is byte-for-byte the same for every user: `{"jsonrpc":"2.0","id":1,"method":"resolve","params":{}}`.
2. Every lookup is answered **on your machine** from that list: typing a name, re-checking a saved contact just before paying, and showing names in payment history.
3. **Fail closed.** If the mixnet is off or still connecting, names say so. There is no fallback to the normal internet.

The hard part was underneath: ZNS speaks JSON-RPC, which needs HTTP POST, and Zingo's mixnet code could only do GET. We added POST over the mixnet in zingolib and exposed it to the Electron main process only.

```
Renderer (React)            NameResult / contacts / history
   | IPC zns:resolve, zns:reverse, zns:warm   (no network)
Electron main               public/znsDirectory.js holds the list, answers locally
   | mixnetPost(url, fixedBody)   only the hardcoded ZNS hosts, only if mixnet ready
native.node                 mixnet_post_json   (wallet lock held only to take a route)
   |
zingolib -> zl-netutils     POST over SOCKS5 (socks5h: DNS resolves at the exit), no redirects
   |
Nym mixnet -> HTTPS -> ZNS server
```

**What the challenge asked for.** The [Zingo × ZNS challenge](https://buildz.cash/challenge/zingo) lists six ideas, "not mandatory requirements". Where we stand on each:

| # | Challenge idea | Here |
|---|---|---|
| 1 | POST in zingolib's Nym integration, for ZNS lookups | **Done**, on both of Zingo's Nym transports: the `nym-proxy` one Zingo PC 3.1.1 ships, and the in-wallet client on `dev`. |
| 2 | Reverse lookup in payment history, routed through Nym | **Done, without asking at all.** A reverse-lookup request would hand the server your payment history even through Nym, so History names payments from the local list and sends nothing. |
| 3 | Zcash.me profile verification before payment | Not done. |
| 4 | In-app name registration | **Done**: Get a name, above. Moving a name to a new address uses the mint's one-time-code flow, which we ran by hand ([name-moved.md](evidence/name-moved.md)) but did not build into the app. |
| 5 | Name-holder petitions | Not done. |
| 6 | Message signing, identity verification | Not done. We show the opposite warning: a name pointing at an address proves nothing about who owns it. |

## 3. Zcash Integration

**How it uses and contributes to Zcash, and which tools, libraries and protocols:**

- Built into **Zingo PC** (Electron wallet) and **zingolib** (its Rust wallet library), using zingolib's Nym mixnet transport.
- Uses the **Zcash Names** resolver JSON-RPC API (`resolve` with no query; `list_names` paging if the list is ever too big).
- Payments are made on **Zcash testnet** with the wallet's normal send flow.

**What remains private, and who can access what:**

| Party | Before | After |
|---|---|---|
| ZNS server | Your IP, each name you look up, and when | That some Nym exit downloaded the public list |
| Your internet provider | That you contact the ZNS server, and when | Nym traffic |
| Nym exit | Nothing | That someone contacted the ZNS server. Not the content, not your IP |

**Not solved, and we say so:**
- The ZNS server could serve a false list. Every download checks that the server reports the published viewing key and treasury and is synced, which catches a wrong or stale server, not a dishonest one: the server reports its key itself.
- Wallet sync still uses the normal internet. That is Zingo's existing choice.
- A name pointing at an address proves nothing about who owns it: the mint does not challenge new claims. History therefore shows `ZNS: name.zec · u1abc…xyz`, never the name alone, and your own contact label always wins.
- With the `nym-proxy` transport (Zingo PC 3.1.1), the list download may share a Nym exit with the wallet's own traffic. That exit could link "talks to ZNS" with "talks to a Zcash server". It still sees no name and no IP. The in-wallet client takes a fresh exit for every request, which removes this.
- **Get a name** reveals the name to the ZNS mint when the claim payment arrives, as every claim does. It's the one moment a name leaves the machine, and only inside the encrypted memo of a shielded payment.
- The "View on zcashnames.com" button opens the explorer in your browser with the name in the URL. That is a deliberate click and stays as it is.

## 4. Installation

**Quickest: the prebuilt AppImage** (Linux x86_64, no build). Download `Zingo-PC-Private-Names-x86_64.AppImage` from the [release](https://github.com/aaronamire/zingo-private-names/releases/tag/linux-appimage-2026-12-20), `chmod +x` it and run it, then go to section 5. It was built by CI from the submitted commits (zingo-pc `b741cf62`, zingolib `1e6b01c5`) and tested with a testnet wallet on 20 Dec: names over Nym, Get a name, mixnet off ([clean-clone.md](evidence/clean-clone.md)). It is unsigned: testnet only.

**From source.**

**Prerequisites and dependencies:** tested on Linux x86_64 (Arch, and Ubuntu 24.04 in CI). You need:

- Node 22 (Node 26 is refused by a dependency) and Yarn 1
- rustup (the right Rust version installs itself from `rust-toolchain.toml`)
- a C toolchain, cmake, the protobuf compiler, sqlite and pkg-config. On Ubuntu: `sudo apt-get install build-essential cmake protobuf-compiler libsqlite3-dev pkg-config`, plus Electron's usual libraries (`libgtk-3-0 libnss3 libasound2t64`)
- about 30 GB free disk and 8 GB RAM

**Installation steps:**

```bash
git clone --recurse-submodules https://github.com/aaronamire/zingo-private-names
cd zingo-private-names/zingo-pc
yarn setup     # JS dependencies, about 3 min
yarn neon      # Rust addon, builds zingolib from our fork at the pinned commit: 13 to 25 min
yarn mixnet    # Zingo's nym-proxy, built from the same zingolib commit: about 20 min
```

We ran exactly these steps in a fresh folder on 19 Dec, then `yarn start` ([clean-clone.md](evidence/clean-clone.md)). Nothing points at a local path: `zingo-pc/native/Cargo.toml` pins zingolib, pepper-sync and zl-netutils to `aaronamire/zingolib` by exact commit, and `yarn mixnet` reads the same commit from `Cargo.lock`. The `zingolib/` submodule is there to read the change; the build doesn't need it.

## 5. Running the Project

**Configuration requirements:** none. No API keys or config files; the ZNS endpoints are built in. The steps below use a new testnet wallet and Zingo's default Mixnet Mode.

**Commands to run the project:** from source, as below; or start the AppImage.

```bash
cd zingo-pc
yarn start     # dev server, then the Electron window
```

**Steps and expected results:**

1. **Add a testnet wallet:** Add wallet > Testnet > new seed. Keep **Mixnet Mode** on (the default). Within about a minute the sidebar says "Mixnet ready".
2. **Check the server:** the sidebar shows the wallet's lightwalletd server. If sync says "wallet height … is more than 1000 blocks ahead", Zingo's automatic pick has landed on a stale testnet server (it happened to us). Choose Settings > Server > List > `https://testnet.zec.rocks:443`.
3. **Look up a name:** in Send, type `amsterdam`. Expected: `amsterdam.zec`, then "Not in your contacts · utest1…v3vty7" within a second. Type `zzqqnotaname`: "No one has this name yet. Check the spelling."
4. **Fail closed:** Settings > Manage Nym > switch the mixnet off, and type a name again. Expected: "Names are unavailable while the Nym mixnet is off." Nothing is sent anywhere.
5. **Pay a name:** get test coins (the Valar faucet at https://faucet.testnet.valargroup.dev pays 0.125 TAZ to a unified address), pick `amsterdam.zec` from the result, Review & send. The confirm dialog says "ZNS re-check: confirmed that the name still resolves to this exact address before signing." Afterwards History shows `ZNS: amsterdam.zec · utest15w…puv3vty7`.

6. **Get a name:** Receive > Get a name. Type a long unused name (10 or more characters cost $18 a year). Expected: "…zec is free." and the price in TAZ. Review in Send fills Send with the ZNS treasury, the amount and the memo `ZNS:claim:1y:<name>:<your address>`. Sending it registers the name; it then resolves to your address within a few minutes. If a name is taken or reserved, the mint refunds the payment less 0.001.

Mainnet names work the same in a mainnet wallet (439 names on 19 Dec). We used testnet for every payment.

On Linux without a polkit agent, Zingo asks "Authorize transaction?" in a small window that can open behind the main one.

## 6. Testing

**Steps to test the project:** the live steps in section 5, and the automated tests:

```bash
cd zingo-pc
node scripts/generate-swapkit-secrets.js     # once: the swap suites import a generated placeholder
CI=true node scripts/test.js --watchAll=false # JS tests; does not rebuild the native addon (yarn test does)
cd ../zingolib
cargo test -p zl-netutils --features socks5-fetch --lib socks5_fetch
cargo test -p zingolib --features nym --lib mixnet
```

**Expected results:** all JS suites and both Rust suites pass. On the submitted commit (zingo-pc `b741cf62`), CI ran the full JS suite: [183 suites, 2,280 tests](https://github.com/aaronamire/zingo-pc/actions/runs/50471990551) in upstream Zingo PC's own CI, which also builds the native addon, and [182 suites, 2,272 tests](https://github.com/aaronamire/zingo-pc/actions/runs/50471986611) in our checks. The Rust suites: 10 netutils and 166 zingolib mixnet tests (`evidence/rust-tests.txt`).

CI runs these on every push (badges at the top): formatting, all JS suites, both Rust suites, and a `cargo check --locked` of the native addon from a clean checkout against the pinned zingolib fork. Upstream Zingo PC's own CI, which builds the addon and runs its full suite, also passes on this branch.

Key tests:
- `src/utils/znsDirectory.test.js`, **privacy**: resolves and reverses many names and checks that every request body is exactly the fixed one, and that no name ever appears in a URL or body.
- `src/utils/znsDirectory.test.js`, **no clearnet path**: with the mixnet refused, zero clearnet requests. No file loads `zcashname-sdk`. The renderer cannot reach the native POST.
- `src/utils/znsDirectory.test.js`, **server identity**: a list is used only from a server reporting the published registry and synced; a server briefly "not synced" between blocks is asked again once, and the list fetched meanwhile is not used.
- `src/utils/znsClaim.test.ts` and `ClaimNameModal.test.tsx`, **Get a name**: every price row and the mint's rounding; Send receives exactly the treasury, amount and memo; a name taken in the last minute is caught; an unavailable list is never shown as "free"; nothing but the local list and the treasury constant is asked.
- `socks5_fetch` Rust tests: a POST carries its body and content type, does not follow a redirect, and respects the size limit.
- `mixnet` Rust tests: the ZNS POST is mixnet-only (no poster when the transport is unattached or off, even under the "send over the normal internet" policy). A non-https or non-443 URL, a zero timeout and a body limit over 4 MiB are refused before any route is taken.

Live evidence is in `evidence/`:
- `capture.md`: **the before and after.** With the same wallet and the same three lookups, stock Zingo PC made 3 DNS questions and 3 TLS connections to `light.zcash.me` from the machine. Ours made none: 0 of 68,129 captured packets off loopback mention a ZNS host or a name. The host appears only on loopback, handed to the local Nym proxy.
- `payment.md` and `screens/`: the testnet payment to a contact saved from a name, the pre-payment check over Nym, and the name in History.
- `name-moved.md`: we registered `privatenamestest` on testnet, saved it as a contact, moved it to another address through the mint's one-time-code flow, and then started a payment to the contact. The wallet downloaded a fresh list over Nym and showed "privatenamestest.zec points to a new address" before anything was signed.
- `timing.md`: list downloads over Nym, including the failures.
- `mixnet-off.txt`: with the mixnet off, every lookup refuses and nothing is downloaded.
- `lock-test.txt`: the wallet stays writable during a download.
- `jest-full-run.txt` (181 suites, 2,233 tests pass, run locally at zingo-pc `d97e5865`, before the post-opening features; for the submitted commit see the CI runs above) and `rust-tests.txt` (10 netutils + 166 zingolib mixnet tests pass).
- `clean-clone.md`: the README's install steps run in a fresh folder, and the AppImage, both tested with names over Nym.
- `identity-check.md`: every endpoint reports the published registry; the check live in the app over Nym; the "not synced between blocks" finding.
- `claim-name.md`: Get a name, live.
- `track-b.md`, `trackb-live-series.txt` and `trackb-lock-test.txt`: the port to Zingo's in-wallet Nym client, live.
- `phase0/`: the first POSTs over Nym, with curl.

## 7. Project Limitations

**Incomplete features:** challenge ideas 3 (Zcash.me profile verification), 5 (petitions) and 6 (message signing) are not built. Moving a name to a new address is not in the app (we did it by hand, `evidence/name-moved.md`). Names are not shown for received payments, because a shielded payment does not say who sent it.

**Known issues:** see "Not solved" in section 3, and:
- **Nym can be slow or silent.** Measured from our dev machine (`evidence/timing.md`): a successful list download took 3 to 34 s, and for a stretch the tunnel carried nothing while Zingo still showed "ready". Names then say "Could not load names right now" and nothing falls back to the normal internet. Lookups are usually instant, because main keeps the list loaded in the background.
- Before a payment to a contact saved from a name, the wallet wants a list under 60 s old. If Nym can't deliver one within 30 s, the payment goes to the saved address with "could not check", which is Zingo's existing behaviour.
- The name lookup failure texts are in all five of Zingo's languages. The Spanish, Portuguese, Russian and Turkish versions were written with AI help and are not yet checked by native speakers.
- **Two Nym transports.** The submission is built on the `nym-proxy` transport that Zingo PC 3.1.1 ships. Zingo PC `dev` has since moved to a Nym client inside the wallet (PR #531). We ported to it: `NetworkAccess::post_json` in zingolib, and our Zingo PC changes on current `dev` (branch `feat/zns-over-nym4`). It works live on testnet ([track-b.md](evidence/track-b.md)), but it builds on a Zingo branch that hasn't been released yet, so the capture and the install steps here stay on Track A.
- **Get a name prices at Zingo's ZEC rate, not the mint's.** The mint uses the most favourable of its last 120 price readings, so the two differ slightly. We add 2%. The mint keeps any overpayment and refunds an underpayment less 0.001; the screen says so. Names reserved for Zcash.me profile holders can't be checked locally, so a claim for one is refunded less 0.001.

## 8. Demo

- Video (2:56, testnet, live): [https://t.me/zcashkz/1850](https://t.me/zcashkz/1850) (Telegram, Build Weekend Submission topic)
- Code: `zingo-pc/` and `zingolib/` submodules, branch `feat/zns-over-mixnet`.

## Built before the event

Built from Fri 18 Dec 2026 until before the opening at Sat 19 Dec 11:00 Astana (06:00 UTC): the zingolib POST change, the native method, the name directory, the UI changes and their tests (tagged `mvp` in both forks), the startup migration retry, the network capture, the testnet payment and the History check. Git history has the exact times, and the tag `pre-event-2026-12-19` (in this repo and both forks, with a [verification bundle](https://github.com/aaronamire/zingo-private-names/releases/tag/pre-event-2026-12-19)) marks the state at 21:35 UTC on 18 Dec. Anything committed after the opening is listed here before submission.

## Work after the opening

The event opened Sat 19 Dec 2026, 11:00 Astana (06:00 UTC). Everything above was built before then. Since the opening:

- README: the AppImage download, the clean-clone results.
- `evidence/clean-clone.md` (the test itself ran 05:45 to 06:30 UTC).
- `PROGRESS.md` status update.
- `evidence/capture.md`: the capture re-run with the final build from the clean clone (06:37 UTC): again 0 off-loopback packets mention a ZNS host or a name, now 0 of 96,540.
- **Server identity check** (zingo-pc `11607032`, `1bb9e0f9`): the `status` request, the check and its retry; `evidence/identity-check.md`.
- **Get a name** (zingo-pc `ce1599d3`, `1bb9e0f9`): claim a name from Receive; `evidence/claim-name.md`.
- History drawer text translated (zingo-pc `43020b08`); a formatting fix (zingo-pc `b741cf62`).
- **Port to Zingo's in-wallet Nym client**: zingolib `029e3ca8` (branch `feat/zns-post-nym4`) and zingo-pc `d9aa73f2` (branch `feat/zns-over-nym4`); `evidence/track-b.md`.
- `HOW-IT-WORKS.md` sections 6 and 7, `DEMO.md` and `UPSTREAM-PR.md` updated for the above.
- 20 Dec, packaging only (no code change): the AppImage rebuilt by CI from the submitted commit and tested (release `linux-appimage-2026-12-20`); the demo video with narration; README: the video link, the template's labels, the CI test counts for the submitted commit; tag `submission-2026-12-20` with its verification bundle.

## Reused, with licenses

This repository and our changes in both forks are open source under the MIT license ([LICENSE](LICENSE)), the same license as Zingo PC and zingolib.

- Zingo PC (MIT), zingolib (MIT), by Zingo Labs.
- zns-resolver API (MIT or Apache-2.0), by ZcashMe. We call it, and copy none of its code.
- Nym mixnet, through zingolib's existing integration.

## AI disclosure

Claude Code (Anthropic) wrote the code and tests in both forks, the evidence scripts and this README draft, working from a plan written by the team. Aaron reviews every change before submission and must be able to explain it. `HOW-IT-WORKS.md` is the walkthrough. zingolib's `AI_POLICY.md` asks for this disclosure, and the commits carry a Co-Authored-By line.
