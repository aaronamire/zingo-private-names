# Private Names for Zingo: handoff to Claude Code

You are the engineer on this project. Read this whole file before you run anything, then work through section 8 in order without waiting for instructions. Section 11 lists the only things you must leave to a human.

Facts marked **[code]** were read directly from the source on 18 Dec 2026 at the commits in section 3. Items marked **[check]** are not verified. Test them, don't assume them. Code in this file is a sketch that has never been compiled.

---

## 1. The situation

**Event:** Zcash Build Weekend Kazakhstan, an online hackathon.

| | Astana (UTC+5) | Shanghai (UTC+8) |
|---|---|---|
| Opens | Sat 19 Dec 11:00 | Sat 19 Dec 14:00 |
| Our code freeze | Sun 20 Dec 19:00 | Sun 20 Dec 22:00 |
| Our submission target | Sun 20 Dec 21:00 | Mon 21 Dec 00:00 |
| Hard deadline | Sun 20 Dec 23:59 | Mon 21 Dec 02:59 |

Building before the opening is allowed if the README says what was built early.

**Team:**
- **Aaron** (Ramazan Amire), Shanghai. The builder. He runs you, reviews your code and must be able to explain it.
- **Nuralikhan Kuzdikbay**, Astana. Not an engineer. He does README text, Russian copy, user testing, the video and the submission form.

**What we enter:** the Zingo x Zcash Name Service challenge ($400 / $200 / $100). Also Developer Tools & Infrastructure ($400 / $200 / $100) if the organizers confirm double entry. Official rule 6.2 allows one category plus one challenge and winning both. The public FAQ has been reported as saying one prize in one category. Nuralikhan is to get a written answer. Nothing in your work depends on it.

**Scoring:** functionality 30%, use of Zcash 25%, usefulness and creativity 20%, privacy and security 15%, code and docs 10%. First place needs 80/100. Complexity earns nothing by itself. Presenting a mock as working breaks the rules.

So: **a small thing that really works beats a large thing that half works.**

---

## 2. The problem we solve

Zcash Names (ZNS) lets a user pay `alice.zcash` instead of a long address. Zingo PC is a desktop Zcash wallet that supports it.

Zingo hides the user's IP when it sends a payment by routing it through Nym, a mixnet. But moments earlier, the name lookup goes over the normal internet:

1. The user types `alice`.
2. 700 ms after typing stops, the app sends `resolve {"query":"alice"}` to the ZNS server, directly from the user's IP. **[code]**
3. The user sends the payment through Nym.

The ZNS server therefore learns "this IP is about to pay alice", and when. That undoes much of what the mixnet was for.

A second gap: payment history shows raw addresses, even when an address has a name. The obvious fix, asking the server "who owns this address?", would hand it the user's payment history.

### What we build

1. **Download the whole name list through Nym, then look names up on the user's machine.** The server sees only that some Nym exit downloaded the public list. It never sees a name, an address or the user's IP.
2. **Show names in payment history from the same local list,** with no request at all.
3. **Fail closed.** If Nym is unavailable, name lookup says so. It never falls back to the normal internet.

This closes a gap Zingo's own maintainer described. Zingo PC PR #439 says routing the lookup over the mixnet "belongs in zingolib" and is "to follow".

### Why it needs real engineering

ZNS speaks JSON-RPC, which needs HTTP **POST**. Zingo's mixnet code supports only **GET**, in both the old and the new version **[code]**. Adding POST is the core of the work, and it is the first idea listed on the challenge page.

---

## 3. Exact state of the code

| Repo | Commit | Note |
|---|---|---|
| `zingolabs/zingo-pc`, branch `dev` | `a300dab3a52ee87afe4d6a21e5f23e1fd6df0c56` | Our base |
| `zingolabs/zingolib` as used by Zingo PC | `1b088d2c63fb798e92799186a2061bcae17260d1` | 9.0.0-rc.0, NU8 ready. Our base |
| `zingolabs/zingolib`, branch `dev` | `7d2ac47ccacf572a1d542bc2eb00afdc5c3ca3ca` | New Nym client |
| `zingolabs/zingo-pc`, PR #531, branch `feat/nym-4-in-process` | `aa1fa3a` | Open. Moves Zingo PC to the new Nym client |
| `zcashme/zns-resolver` | `b5a1ccb78eafe4c3b360f98611906d128496bc08` | Server and SDK |

### 3.1 There are two Nym transports. This is the biggest trap.

| | Track A: what Zingo PC `dev` uses | Track B: where Zingo is going |
|---|---|---|
| How | Separate `nym-proxy` program, SOCKS5 on localhost | Nym client inside the wallet library |
| zingolib | `1b088d2c` | `c50a0bdf1` or later |
| HTTP | `fetch_over_mixnet`, GET only | `NetworkAccess::get`, GET only |
| Exposed to Zingo PC | Yes, `mixnet_fetch` | No. PR #531 **deletes** `mixnet_fetch` and moves non-USD prices to the normal internet |
| Status | Works today | Merged in zingolib on 17 Dec. Issue #3422 lists seven unverified defects. PR #531 was failing its check on 18 Dec |

**Decision: build on Track A.** It is stable and has the full path from Rust to the UI. Put everything behind one function, `mixnetPost(url, body, timeoutMs)`, so nothing above it knows which transport is used. Port to Track B only as a stretch goal (section 8, phase 6).

Stay on the pinned commits all weekend. Do not pull `dev`.

### 3.2 Zingo PC files that matter **[code]**

| File | What it does |
|---|---|
| `public/electron.js`, around line 927 to 975 | `zns:resolve` handler. Uses `zcashname-sdk` 0.12.0, which calls Node's `fetch` directly. 5 s timeout |
| `public/electron.js`, around line 1603 | `native:mixnet_fetch` handler |
| `public/electron.js`, around line 1607 onward | Starts and watches `nym-proxy`. The `mixnet` object holds `intent`, `phase`, `wallet`, `socks5Addr` |
| `public/preload.js` | Allowlists: native methods (around line 74) and IPC channels (`zns:resolve` around line 166). New channels must be added here |
| `native/src/lib.rs`, line 2574 | Rust `mixnet_fetch`, exported at line 153 |
| `src/native.node.d.ts`, line 91 | TypeScript declarations for native methods |
| `src/utils/zns.ts` | Renderer side: `resolveZnsAlias`, 5 minute cache, name rules |
| `src/components/send/components/NameResult.tsx` | `useNameLookup` and the result under the recipient field |
| `src/components/send/recheckZnsContacts.ts` | Asks the name again just before paying a saved contact. 8 s timeout |
| `src/components/send/useSendFlow.ts`, around line 247 | Calls the recheck |
| `src/components/addressBook/Addressbook.tsx`, around line 348, and `AddressbookImpl.ts`, around line 208 | Other callers of `resolveZnsAlias` |
| `src/components/history/History.tsx`, line 89 | `contactOf`, a map from address to contact label |
| `src/components/history/components/TransferRow.tsx` | One history row. Shows contact, else short address |
| `src/components/history/components/TransferDrawer.tsx` | Detail panel |
| `src/i18n/translations/{en,es,pt,ru,tr}.json` | UI text |
| `src/__mocks__/electronBridge.ts` | Test mock for the native bridge |

### 3.3 zingolib files at `1b088d2c` **[code]**

| File | What it does |
|---|---|
| `crates/netutils/src/socks5_fetch.rs` | `GetRequest` builds the HTTP request. `ConduitDial::fetch_response` is the GET with a body limit |
| `crates/zingolib/src/mixnet/fetch.rs` | `fetch_url`, `MixnetFetch`, `MixnetFetchError`, `FETCH_BODY_LIMIT` = 1 MiB |
| `crates/zingolib/src/lightclient/mixnet.rs`, line 1106 | `LightClient::fetch_over_mixnet` |
| `crates/zingolib/src/mixnet/probe.rs`, line 141 | `probe_eligible`: only https on port 443 |

### 3.4 ZNS server API **[code]**

JSON-RPC over HTTP POST, `content-type: application/json`.

| Network | Endpoints, in order |
|---|---|
| Mainnet | `https://main.zcashnames.com`, then `https://light.zcash.me/zns-mainnet` |
| Testnet | `https://light.zcash.me/zns-testnet` |

| Method | Params | Use |
|---|---|---|
| `resolve` | `{}` | **Every name in one reply. The only lookup call we make** |
| `resolve` | `{"query":"alice"}` | Leaks the name. Never use |
| `reverse_lookup` | `{"address":"u1..."}` | Leaks the address. Never use |
| `list_names` | `{"limit":500,"offset":0}` | Paged list. Fallback if the full list is too big |
| `status` | `{}` | `synced_height`, `synced`, `viewing_key`, `treasury_address` |

Send exactly this body every time, so all users look the same:

```json
{"jsonrpc":"2.0","id":1,"method":"resolve","params":{}}
```

Each record has `name`, `address`, `txid`, `height`, `last_action`, `expires_at`. Confirm the exact JSON against a live reply first. **[check]**

The resolver is MIT or Apache-2.0, and the TypeScript SDK, zingolib and Zingo PC are MIT. Keep all license notices.

---

## 4. Issues you must solve

Each of these will break the feature or its privacy claim if missed.

**1. No POST over the mixnet.** Add it in zl-netutils, then zingolib, then the native layer. See section 6.

**2. Upgrading the SDK would make the leak worse.** `zcashname-sdk` 0.19.0 already downloads the full list, so bumping the version looks like the fix. It is not. Its constructor immediately calls global `fetch` over the normal internet, then repeats every 30 seconds **[code]**. It has no way to plug in another transport. **Do not construct its `ZNS` class.** Remove the dependency and write a small client.

**3. The wallet lock.** Native `mixnet_fetch` holds the wallet's read lock for the whole network call **[code]**. Anything needing the write lock waits behind it. A 45 s download would freeze sending, syncing and reconnecting. Take the lock only to get an owned transport handle, release it, then do the network call.

**4. Body size limit.** The limit is 1 MiB. ZcashMe measured 425 names at 136 KB in November, about 320 bytes each, so 1 MiB holds only about 3,200 names. Registration has grown since. Use 4 MiB for this call, which is the server's own maximum. If the server answers error `-32008`, page through `list_names`.

**5. Existing timeouts are too short.** 5 s for a lookup and 8 s for the pre-payment recheck were set for the normal internet. Lookups become instant once the list is loaded, but the first download over Nym can take much longer. Measure it.

**6. "Not found" must mean not found.** If the list has not loaded, the answer is "unavailable", never "no one has this name". The contact recheck treats `not-found` as "name gone" and **blocks the payment**, so a wrong `not-found` is a real bug.

**7. Stale names send money to the wrong person.** If an owner moves their name, an old list still points to the old address. Rules in section 5.3.

**8. A name on an address is not proof of identity.** The mint challenges updates, releases and listings with a one-time code, but never challenges new claims **[code]**. So it appears anyone can register a name that points at someone else's address. A stranger could make your history say something false. Therefore:
- A saved contact label always wins over a ZNS name.
- Show the short address next to the name, never the name alone.
- Mark it clearly as a ZNS name, for example `ZNS: alice.zcash`.
- If several names share one address, show the first alphabetically plus a count.

**9. Redirects.** `reqwest` follows redirects by default. A redirect could send the POST to another host. Turn redirects off for POST.

**10. Keep the new power out of the UI layer.** Do not expose a general "POST anything" method to the renderer. Only the Electron main process may call it, and only for the hardcoded ZNS hosts.

**11. Received payments have no sender.** Shielded payments do not reveal who sent them, so history can only name people the user paid. Don't try to label incoming ones.

**12. Names longer than 32 characters.** The server answers `null` for them when asked by name. Match that: treat them as not found.

**13. Shared exit.** On Track A the list download may use the same Nym exit as the wallet's own traffic. That exit could see that one client talks to both ZNS and a Zcash server. It still can't see names or the user's IP. State it in the README.

---

## 5. Design

```
Renderer (React)
  NameResult / contacts / history
      |  IPC: zns:resolve, zns:reverse, zns:state
      v
Electron main: public/znsDirectory.js
  holds the list in memory, answers locally
      |  mixnetPost(url, fixedBody, timeoutMs)
      v
native.node: mixnet_post_json      (wallet lock held only to get a handle)
      v
zingolib -> zl-netutils: POST over SOCKS5 (socks5h, so DNS resolves at the exit)
      v
Nym mixnet -> HTTPS -> ZNS server
```

### 5.1 `public/znsDirectory.js`

Plain CommonJS, no Electron import, transport injected, so it can be tested alone. Follow the pattern of `public/serverRegistry.js` and its test `src/utils/serverRegistry.test.js`.

```js
createZnsDirectory({ post, now, networks, onChange })
  .refresh(chain, { maxAgeMs })  // one download at a time per chain
  .resolve(chain, name)          // { ok:true, address } | { ok:false, reason }
  .reverse(chain, addresses)     // { [address]: [names] }
  .state(chain)                  // { phase, count, fetchedAt, bytes, error }
```

Two maps per chain: name to record, and exact address to names. Validate every record before use: name matches `^[a-z0-9]{1,63}$`, address is a string with the right prefix for the chain (`u1` or `utest1`). Build the new maps completely, then swap them in. One malformed reply must never replace a good list.

### 5.2 Reasons

Keep the existing ones: `not-found`, `network`, `unsupported-chain`, `invalid-name`. Add `loading`, `mixnet-not-ready` and `mixnet-off`.

| Reason | Text for the user |
|---|---|
| `loading` | Loading names privately... |
| `mixnet-not-ready` | Names need the Nym mixnet, which is still connecting. |
| `mixnet-off` | Names are unavailable while the Nym mixnet is off. |
| `network` | Could not load names right now. Try again in a moment. |
| `not-found` | No one has this name yet. Check the spelling. |

### 5.3 Freshness

These are starting values. Adjust them after measuring.

| When | Rule |
|---|---|
| Wallet open and mixnet ready | Download now, then every 5 minutes with random jitter |
| Typing a name | Use the list if it is under 5 minutes old. This matches today's cache |
| Before paying a contact saved from a name | List must be under 60 s old, else refresh with a 30 s limit. On failure keep today's behavior: pay the saved address and show "could not check" |
| Failed refresh | Keep the old list until it is 5 minutes old, then report unavailable. Retry with backoff |
| Wallet or network switched | Never mix mainnet and testnet lists |

### 5.4 What we claim and don't claim

| Party | Before | After |
|---|---|---|
| ZNS server | Your IP, each name you look up, and when | That some Nym exit downloaded the public list |
| Your internet provider | That you contact the ZNS server, and when | Nym traffic |
| Nym exit | Nothing | That someone contacted the ZNS server. Not the content, not your IP |

**Not solved, say so openly:**
- The ZNS server could serve a false list. Comparing its `viewing_key` with the published one catches a wrong server, not a dishonest one, because the server reports the key itself.
- Wallet sync still uses the normal internet. Zingo chose that.
- Names pointing at an address prove nothing about who owns it.

---

## 6. The Rust change, Track A

Sketch only. Read the surrounding code and match it.

**`crates/netutils/src/socks5_fetch.rs`**: extend `GetRequest` instead of copying it.

```rust
struct HttpRequest<'a> {
    socks5_proxy: Option<&'a str>,
    url: &'a str,
    json_body: Option<&'a str>,   // None = GET, Some = POST
    request_timeout: Duration,
    connect_timeout: Duration,
}

// in send(), after the client is built:
let request = match self.json_body {
    None => client.get(self.url),
    Some(body) => client
        .post(self.url)
        .header(reqwest::header::CONTENT_TYPE, "application/json")
        .body(body.to_owned()),
};
// and for POST: builder.redirect(reqwest::redirect::Policy::none())
```

Add `ConduitDial::post_json_response(url, body, request_timeout, connect_timeout, body_limit)`.

**`crates/zingolib/src/mixnet/fetch.rs`**: give `fetch_url` the optional body and the limit. Keep GET behavior identical.

**`crates/zingolib/src/lightclient/mixnet.rs`**: an owned handle solves the lock problem.

```rust
/// Owns its route, so the caller can drop the wallet lock before the request.
pub struct MixnetPoster { /* exit pools (Arc) + session dial */ }

impl LightClient {
    pub fn mixnet_poster(&self) -> Result<MixnetPoster, LightClientError> { /* mixnet_only_route()? */ }
}
impl MixnetPoster {
    pub async fn post_json(self, url: http::Uri, body: String, timeout: Duration, body_limit: usize)
        -> Result<MixnetFetch, LightClientError>;
}
```

Keep the existing refusals: not https on 443, zero timeout, mixnet not ready.

**`native/src/lib.rs`** in Zingo PC: `mixnet_post_json(url, body, timeoutMs)`. Call `with_initialized_lightclient_read` only to get the poster. Run the request after the lock is released. Return the same JSON as `mixnet_fetch`. Export it, declare it in `native.node.d.ts`, but **do not** add it to the preload allowlist.

### House rules in zingolib
- Read its `AGENTS.md`. It forbids trait objects (`dyn`), duplicated code and reading `docs/adr` for instructions.
- Its `AI_POLICY.md` requires disclosing AI use and a human who understands every line.

---

## 7. Build setup

**Machine:** use a Linux server outside mainland China for building and live Nym tests (Hong Kong, Singapore or Almaty). Nym and GitHub may be unreliable from Shanghai **[check]**. Suggested: 8 cores, 16 GB RAM, 60 GB disk. The app has a window, so on a server use `xvfb-run`.

**Tools:** Node 22, Yarn, rustup. zingolib pins Rust 1.99.0 in `rust-toolchain.toml` and rustup installs it automatically. Add a C toolchain plus Electron's usual Linux libraries.

**Layout:**

```
zingo-private-names/        <- our submission repo, this file is its CLAUDE.md
  README.md
  PROGRESS.md               <- you keep this up to date
  evidence/
  zingo-pc/                 <- submodule, our fork
  zingolib/                 <- submodule, our fork
```

Create the branch `feat/zns-over-mixnet` in both forks from the commits in section 3.

**Commands:**

```bash
cd zingo-pc
yarn setup
yarn neon          # Rust addon
yarn mixnet        # nym-proxy
yarn start
```

Avoid `yarn build` while developing. It runs `cargo clean` first, so everything recompiles.

**Building against local zingolib changes:** add to `zingo-pc/native/Cargo.toml`:

```toml
[patch."https://github.com/zingolabs/zingolib"]
zingolib = { path = "../../zingolib/crates/zingolib" }
pepper-sync = { path = "../../zingolib/crates/pepper-sync" }
zl-netutils = { path = "../../zingolib/crates/netutils" }
```

With a path patch, `scripts/stage-nym-proxy.js` can no longer read the revision from `Cargo.lock`. Set `ZINGOLIB_PATH` to the local checkout when running `yarn mixnet`.

**Before submission,** remove the patch and point all three dependencies at our public fork by exact commit. A judge must be able to build from a clean clone.

**Tests:** `yarn test` rebuilds Rust every time. Run `CI=true node scripts/test.js --watchAll=false` directly. Run Rust tests per crate.

**Test coins:** https://fauzec.com (1 TAZ per address per day) and https://faucet.testnet.valargroup.dev (0.125). They have human checks, so Aaron or Nuralikhan does this.

---

## 8. Work plan

Record the result of every phase in `PROGRESS.md`, with real output. Commit at the end of each phase.

### Phase 0: go or no-go (limit 3 hours)

| Check | Pass |
|---|---|
| Build unchanged Zingo PC at the pinned commit | App opens |
| Open a **testnet** wallet with the mixnet on | Mixnet shows ready and the wallet syncs past NU8 |
| Find the proxy address. `nym-proxy` prints `SOCKS5_ADDR=` and main logs it | Address found |
| Run the command below three times | 3 of 3 return a list. Save time and size |
| Search both Zingo repos for new work on ZNS over the mixnet | Nothing competing. The only open Zingo PC PR on 18 Dec was #531 |

```bash
curl --socks5-hostname 127.0.0.1:PORT -sS \
  -w '\n%{http_code} %{size_download} bytes %{time_total}s\n' \
  -H 'content-type: application/json' \
  -d '{"jsonrpc":"2.0","id":1,"method":"resolve","params":{}}' \
  https://light.zcash.me/zns-testnet
```

Repeat for mainnet to learn the real list size. Save one reply as a test fixture.

**Decide:**
- All pass: continue.
- Build fails after 3 hours: stop and tell Aaron. The backup project is a ZIP-321 payment link checker, which needs no wallet build.
- Build works but Nym POST fails from every network: tell Aaron, then build phases 2 to 4 with the list over the normal internet. Names and addresses stay private, the IP does not. Describe it exactly that way.

### Phase 1: POST over the mixnet
Section 6. **Done when** a Rust test posts to a local server and checks method, body and header, GET tests still pass, and a live call returns the testnet list through `mixnet_post_json`.

### Phase 2: local directory and forward lookup
`znsDirectory.js`, the new `zns:resolve`, the new reasons and texts, `zcashname-sdk` removed. **Done when** typing a real testnet name shows its address, turning the mixnet off shows "unavailable", and no request contains the name.

**This is the minimum we can submit. Tag it `mvp`.**

### Phase 3: pre-payment check
Wire `recheckZnsContacts` to the freshness rules. Check the startup migration of old contacts in `AddressbookImpl.ts` too: it has its own timeout and runs before Nym is ready. **Done when** tests cover a name that moved, a name that is gone, and a list that can't load, and a testnet payment to a name succeeds.

### Phase 4: names in history
`zns:reverse`, then `TransferRow` and `TransferDrawer`, following issue 8. Include ZNS names in history search. **Done when** the payment from phase 3 shows its name, and a contact label still wins.

### Phase 5: evidence, README, clean build
Sections 9 and 10. **Feature freeze: Sun 12:00 Shanghai.** After that only fixes.

### Phase 6: only if everything above is finished
Port to Track B. In `crates/netutils/src/uplink/access.rs`, `NetworkAccess` is `Clone` and has `get()`, which calls `fetch()`. Add `post_json()` sharing that function, and let the wallet hand out a clone of its access. Keep it on a separate branch. The submission stays on Track A.

### If time runs out
Cut in this order: phase 6, history search, phase 4, phase 3 refinements. Never cut fail-closed behavior, tests or the README.

---

## 9. Tests and evidence

**Automated:**
- Directory: parsing, case, 32 and 63 character names, several names on one address, malformed reply keeps the old list, mainnet and testnet kept apart, one download at a time, old list expires.
- **Privacy test, the most important one:** record every call to `post` while resolving and reversing many names. Every body must be byte-for-byte the fixed one from section 3.4.
- **No clearnet path:** with the mixnet off, zero requests are made. Stub global `fetch` to throw. Also check that no file imports `zcashname-sdk`.
- Lock: while a slow POST is running, another native call needing the write lock completes.
- Rust: POST body and header, size limit, redirect not followed, refusals.

**Live, saved in `evidence/`:**
1. **Before and after capture.** Record DNS and TLS server names with `tshark` while typing a name. Stock app: `light.zcash.me` appears. Ours: it does not. The wallet's sync servers still appear in both, so filter to ZNS hosts and explain that.
2. **Timing.** At least 10 list downloads over Nym: median, slowest, failures, bytes. Report failures honestly.
3. **A testnet transaction** to a resolved name, with its txid.
4. **The mixnet-off case.**

Never put seeds, viewing keys or private addresses in evidence.

---

## 10. Submission package

**README.md** at the root must follow the official template: https://buildz.cash/guides/PROJECT-README-TEMPLATE.md . Include:
- Team, names and roles
- The problem, who it is for, how it works
- Zcash use, what is private and who can see what (section 5.4)
- Install, run and test steps that work on a clean machine, with expected results
- Network used: testnet for payments
- What was built before Sat 19 Dec 11:00 Astana
- What was reused, with licenses: Zingo PC, zingolib, Nym
- AI disclosure: Claude Code wrote which parts, Aaron reviewed them
- Limitations

Don't claim to be the first. Vizor wallet already routes ZNS lookups through Tor, and the ZNS SDK already has local forward lookup. Our claim is: in Zingo, over Nym, in both directions, with no name or address leaving the machine.

**Video outline (3 minutes maximum, recorded by Nuralikhan):**
1. 0:00 The problem in one sentence
2. 0:20 Stock Zingo: type a name, the ZNS server appears in the capture
3. 0:50 Ours: same name, it doesn't
4. 1:20 Send test coins to the name, then show it in history
5. 2:00 Mixnet off: it refuses instead of leaking
6. 2:25 Tests pass, and what is not solved

**Give Aaron:** repo URL, full hash from `git rev-parse HEAD`, test output and the demo steps.

---

## 11. How to work

**Do on your own:** read, write, build, test, debug, commit, push to our own forks and repo, decide anything not listed below.

**Leave to a human:**
- Posting on Telegram, Luma, or the submission form
- Opening pull requests, issues or comments on other people's repos
- Creating accounts, handling passwords, passing human checks
- Anything using real ZEC. **Testnet only**
- Changing the project idea

**Never:**
- Commit seeds, keys, `.env` files or wallet files
- Add a fallback to the normal internet, even behind a flag
- Show mocked data as real
- Use root-level system changes to get around a build error without saying so

**When stuck:** 45 minutes on one problem, then write down what you tried, take the simplest alternative that keeps the privacy claim true, and move on. If nothing keeps it true, stop and ask Aaron.

**If this file is wrong:** trust the code, fix the plan, and note it in `PROGRESS.md`.

**Keep `PROGRESS.md` current** with: current phase, what works (with proof), what is broken, decisions and why, next step. A new session must be able to continue from it alone.

**At the end of each phase tell Aaron,** in a few plain lines: what works, what doesn't, what you need from him. He has to explain this code to judges, so add a short "how it works" note for each part you finish.

---

## 12. Start here

1. Create the workspace and forks (section 7). If GitHub login is missing, ask Aaron once.
2. Create `PROGRESS.md`.
3. Run phase 0.
4. Report go or no-go with the real numbers, then continue straight into phase 1 if it passed.
