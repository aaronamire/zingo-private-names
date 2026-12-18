# Private Names for Zingo

Zcash Names lookups in the Zingo PC wallet that never tell the name server which name you are about to pay, or whom you paid.

> Status: work in progress for Zcash Build Weekend Kazakhstan. Items marked **TBD** are filled in before submission.

## 1. Team

- **Aaron (Ramazan Amire)**, Shanghai. Engineer: built and reviewed the code.
- **Nuralikhan Kuzdikbay**, Astana. Product: README text, Russian copy, user testing, video, submission.

## 2. Project Description

**Problem.** Zingo PC hides your IP when it sends a payment, by routing it through the Nym mixnet. But a moment earlier, when you type `alice`, the wallet asks the Zcash Names (ZNS) server `resolve {"query":"alice"}` directly from your IP. The server learns "this IP is about to pay alice", and when. That undoes much of what the mixnet is for. The obvious way to show names in payment history, asking the server "who owns this address?", would hand it your payment history.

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

## 3. Zcash Integration

- Built into **Zingo PC** (Electron wallet) and **zingolib** (its Rust wallet library), using zingolib's Nym mixnet transport.
- Uses the **Zcash Names** resolver JSON-RPC API (`resolve` with no query; `list_names` paging if the list is ever too big).
- Payments are made on **Zcash testnet** with the wallet's normal send flow.

**Who can see what**

| Party | Before | After |
|---|---|---|
| ZNS server | Your IP, each name you look up, and when | That some Nym exit downloaded the public list |
| Your internet provider | That you contact the ZNS server, and when | Nym traffic |
| Nym exit | Nothing | That someone contacted the ZNS server. Not the content, not your IP |

**Not solved, and we say so:**
- The ZNS server could serve a false list. Comparing its `viewing_key` with the published one catches a wrong server, not a dishonest one.
- Wallet sync still uses the normal internet. That is Zingo's existing choice.
- A name pointing at an address proves nothing about who owns it: the mint does not challenge new claims. History therefore shows `ZNS: name.zec · u1abc…xyz`, never the name alone, and your own contact label always wins.
- With Zingo's current single-proxy setup, the list download may share a Nym exit with the wallet's own traffic. That exit could link "talks to ZNS" with "talks to a Zcash server". It still sees no name and no IP.
- The "View on zcashnames.com" button opens the explorer in your browser with the name in the URL. That is a deliberate click and stays as it is.

## 4. Installation

Prerequisites: Linux x86_64, Node 22 (Node 26 is refused by a dependency), Yarn 1, rustup, a C toolchain, about 30 GB free disk.

```bash
git clone --recursive <this repo>
cd zingo-private-names/zingo-pc
yarn setup
yarn neon      # Rust addon, builds zingolib from our fork
yarn mixnet    # nym-proxy
```

## 5. Running the Project

```bash
cd zingo-pc
yarn start
```

Create or restore a **testnet** wallet, keep Mixnet Mode on, and type a testnet name such as `amsterdam` in the Send screen.

## 6. Testing

```bash
cd zingo-pc
CI=true node scripts/test.js --watchAll=false
cd ../zingolib
cargo test -p zl-netutils --features socks5-fetch --lib socks5_fetch
```

Key tests:
- `src/utils/znsDirectory.test.js`, **privacy**: resolves and reverses many names and checks that every request body is exactly the fixed one, and that no name ever appears in a URL or body.
- `src/utils/znsDirectory.test.js`, **no clearnet path**: with the mixnet refused, zero clearnet requests. No file loads `zcashname-sdk`. The renderer cannot reach the native POST.
- `socks5_fetch` Rust tests: a POST carries its body and content type, does not follow a redirect, and respects the size limit.

Live evidence is in `evidence/`:
- `capture.md`: **the before and after.** With the same wallet and the same three lookups, stock Zingo PC made 3 DNS questions and 3 TLS connections to `light.zcash.me` from the machine. Ours made none: 0 of 68,129 captured packets off loopback mention a ZNS host or a name. The host appears only on loopback, handed to the local Nym proxy.
- `timing.md`: list downloads over Nym, including the failures.
- `mixnet-off.txt`: with the mixnet off, every lookup refuses and nothing is downloaded.
- `lock-test.txt`: the wallet stays writable during a download.
- `jest-full-run.txt` (2,224 tests pass) and `rust-tests.txt`.
- `phase0/`: the first POSTs over Nym, with curl.
- **TBD**: a testnet payment to a name, with its txid.

## 7. Project Limitations

See "Not solved" above. Also:
- **Nym can be slow or silent.** Measured from our dev machine (`evidence/timing.md`): a successful list download took 3 to 34 s, and for a stretch the tunnel carried nothing while Zingo still showed "ready". Names then say "Could not load names right now" and nothing falls back to the normal internet. Lookups are usually instant, because main keeps the list loaded in the background.
- Before a payment to a contact saved from a name, the wallet wants a list under 60 s old. If Nym can't deliver one within 30 s, the payment goes to the saved address with "could not check", which is Zingo's existing behaviour.
- The texts for name lookup failures are English only for now.

## 8. Demo

- Video: **TBD** (recorded by Nuralikhan)
- Code: `zingo-pc/` and `zingolib/` submodules, branch `feat/zns-over-mixnet`.

## Built before the event

Built on Fri 18 Dec 2026, before the opening at Sat 19 Dec 11:00 Astana: the zingolib POST change, the native method, the name directory, the UI changes and their tests, all tagged `mvp` in both forks, plus the startup migration retry. Git history has the exact times. Anything committed after the opening is listed here before submission.

## Reused, with licenses

- Zingo PC (MIT), zingolib (MIT), by Zingo Labs.
- zns-resolver API (MIT or Apache-2.0), by ZcashMe. We call it, and copy none of its code.
- Nym mixnet, through zingolib's existing integration.

## AI disclosure

Claude Code (Anthropic) wrote the code and tests in both forks, the evidence scripts and this README draft, working from a plan written by the team. Aaron reviews every change before submission and must be able to explain it. `HOW-IT-WORKS.md` is the walkthrough. zingolib's `AI_POLICY.md` asks for this disclosure, and the commits carry a Co-Authored-By line.
