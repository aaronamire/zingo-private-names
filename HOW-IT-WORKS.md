# How it works, part by part

Notes for Aaron, to explain each piece to judges. Each part names its files and what to point at.

## 1. POST over the mixnet (zingolib, Rust)

**Files:** `zingolib/crates/netutils/src/socks5_fetch.rs`, `zingolib/crates/zingolib/src/mixnet/fetch.rs`, `zingolib/crates/zingolib/src/lightclient/mixnet.rs`.

Zingo already had a GET through its local Nym SOCKS5 proxy (`reqwest` with a `socks5h://` proxy, so DNS resolves at the Nym exit, not on our machine). ZNS needs JSON-RPC, which is a POST. We generalised the one request builder: `GetRequest` became `HttpRequest` with `json_body: Option<&str>`. `None` sends the same GET as before. `Some(body)` sends a POST with `content-type: application/json` and **turns redirects off**, so a redirect can't carry the body to another host.

One level up, `fetch_url` takes a `FetchRequest { url, json_body, timeout, connect_timeout, body_limit }`. The POST's body limit is capped at 4 MiB (`POST_BODY_LIMIT_MAX`, the ZNS server's own maximum). The 1 MiB GET limit is unchanged.

`FetchRequest::check` holds the refusals that need no network: a URL that is not https on port 443 (the Nym exit policy), a zero timeout, a body limit over 4 MiB. GET and POST both call it **before** asking for a mixnet route, as stock zingolib did for its GET. (Our first version asked for the route first, which broke two existing zingolib tests; caught and fixed on 19 Dec.)

`LightClient::mixnet_poster()` returns a `MixnetPoster`: an owned copy of the route (an `Arc` to the exit pools plus the session's conduit). Holding it needs no borrow of the wallet. That is the fix for the lock problem (part 3).

**A measured fix.** The first live tests failed 7 of 10 times: the SOCKS5 and TLS handshake through Nym often took over 10 s, and zingolib bounded the connect at 10 s (`FETCH_CONNECT_TIMEOUT`, sized for the price GET). A POST now lets the connect use its whole deadline. GET is unchanged. (`evidence/timing.md`)

**Tests:** POST carries the exact body and header. GET still has no body. A 307 redirect is not followed (and a mutation check showed the test fails if the redirect policy is removed). An over-limit reply is refused. The ZNS POST gets no route when the mixnet is unattached or switched off, even under the "send over the normal internet" policy. `check` refuses a bad URL, a zero timeout and an oversized limit. 10 netutils tests, 166 zingolib mixnet tests (`evidence/rust-tests.txt`).

## 2. The native method (Zingo PC, Rust addon)

**File:** `zingo-pc/native/src/lib.rs`, `mixnet_post_json(url, body, timeoutMs)`.

It takes the wallet's **read** lock only long enough to call `mixnet_poster()`, releases it, and then does the network request. The existing `mixnet_fetch` holds the lock for the whole request, so anything needing the write lock (sending, saving, syncing) waits behind a slow Nym round trip.

It is exported from the addon but **not** listed in `public/preload.js`, so the React side cannot call it. Only Electron's main process can.

**Live proof** (`evidence/lock-test.txt`): during our POST, saving the wallet (exclusive lock) took 129 ms. During the old GET it took 1,194 ms, because it waited for the GET to finish.

## 3. The name directory (Zingo PC, Electron main)

**File:** `zingo-pc/public/znsDirectory.js` (plain CommonJS, no Electron, so it is tested on its own).

- Downloads the **whole** name list with one fixed request, `{"jsonrpc":"2.0","id":1,"method":"resolve","params":{}}`. Every user sends exactly these bytes, so the request says nothing about who is asking or what they want.
- Validates every record (name `[a-z0-9]{1,63}`, address with the chain's prefix `u1` or `utest1`). Skips bad ones. A name listed twice with two addresses is trusted with neither.
- Builds two maps (name to address, address to names), then swaps them in in one step. A malformed reply never replaces a good list.
- One download at a time per chain. Mainnet and testnet are kept apart. Mainnet falls back to its second endpoint, and each endpoint gets an equal share of the time (before a payment: 15 s each), so a slow first server can't use up the time the second one needs. If the server ever says the list is too big (`-32008`), it pages through `list_names` with fixed page bodies.
- Answers: `resolve` (forward), `reverse` (address to names, for history), `state`.
- **"not-found" only ever means "the list was here and the name was not in it".** No list means `loading`, `mixnet-not-ready`, `mixnet-off` or `network`. That matters because the pre-payment check blocks a payment on `not-found`.
- Names over 32 characters are not found, as the server answers (they exist: `0x…` and `t1…` squats).

**Freshness:** typing uses a list under 5 minutes old. Before paying a saved contact, the list must be under 60 s old, else it is refreshed with a 30 s limit. History labels use a list up to 15 minutes old (display only). In the background, main refreshes every 3 minutes plus up to 90 s of random jitter, and after a failure retries in 15 s, doubling up to 3 minutes. Each chain has its own schedule.

**Server identity:** next to the list, every download sends a second fixed request, `{"jsonrpc":"2.0","id":1,"method":"status","params":{}}`, the same bytes for every user. The two go out side by side. The list is used only if the server reports the viewing key and treasury address published in the ZNS SDK (written into `ZNS_NETWORKS`) and says it is synced. A server says "not synced" for a few seconds while it takes in a block, so on that answer the directory waits 4 s and asks both requests again, once. The list fetched while the server was behind is never used. A refused server is "unavailable", never "not found". This catches a wrong or stale server. It can't catch a dishonest one, because the server reports its own key.

**Tests** (`src/utils/znsDirectory.test.js`, 53 tests, 11 of them on the identity check): the **privacy test** resolves and reverses many names and checks that every request body is byte-for-byte the fixed one and that no name appears in any URL or body. Plus parsing a real testnet reply, the 32/33/63 character edges, malformed replies keeping the old list, chains kept apart, one download at a time, paging, expiry, no clearnet `fetch` ever called, no file loading `zcashname-sdk`, and the renderer unable to reach the native POST.

## 4. The transport gate (Zingo PC, Electron main)

**File:** `zingo-pc/public/electron.js`, `mixnetPost`.

The directory's only way out. It refuses unless:
1. the URL is one of the three hardcoded ZNS endpoints, and
2. the mixnet is switched on, and
3. the mixnet is ready.

Then it calls `mixnet_post_json`. There is **no clearnet code path at all**: `zcashname-sdk` was removed, because its constructor fetches the list over the normal internet straight away and every 30 s after, with no way to plug in another transport.

Switching the mixnet off clears the lists, so names say "Names are unavailable while the Nym mixnet is off." (`evidence/mixnet-off.txt`: no download attempted while off.)

## 5. The screens (Zingo PC, React)

- **Send** (`NameResult.tsx`): each reason has its own text: "Loading names privately...", "Names need the Nym mixnet, which is still connecting.", and so on. Only `not-found` says "No one has this name yet." The texts are in all five of Zingo's languages (`znsfailure.*` in `src/i18n/translations/`), and a test checks every language has every text.
- **Pre-payment check** (`recheckZnsContacts.ts`): asks for a fresh list. If the name moved, the payment follows it (Zingo's existing flow). If the list can't load, it pays the saved address and says "could not check".
- **Old contacts saved as a name** (`AddressbookImpl.ts`, `resolveStoredZnsAliasesWhenNamesLoad`): at startup they are moved to the address the name points to. Nym is never ready at startup, so this asks again every 30 s, up to 10 times, until names load. A "not found" from a loaded list ends it for that name.
- **History** (`TransferRow.tsx`, `TransferDrawer.tsx`, `useZnsNames.ts`): a payment to an address with a ZNS name shows `ZNS: amsterdam.zec · utest15wkv…`. With several names, the first alphabetically plus a count. A saved contact label always wins. Only sends are named, because a shielded payment does not say who sent it. The detail panel says "not proof of identity", because anyone can register a name pointing at any address. Names are searchable in History.

## 6. Get a name (Zingo PC, React)

**Files:** `src/utils/znsClaim.ts` (the rules, no React), `src/components/receive/components/ClaimNameModal.tsx` (the screen), reached from Receive with **Get a name** on a unified address.

- **Is it free?** Answered from the local list, as the user types. Asking a server "is alice free?" would tell it which name this user wants before they own it. An unavailable list is never shown as "free".
- **Price:** the mint's table (`zcashme/zns-mint`, `pricing.rs`): $12,480 a year for 1 character down to $24 for 9, and $18 for 10 or more. Several years multiply; "forever" is four years' worth. Converted at the ZEC price Zingo already fetches over Nym: whole zatoshis per dollar, rounded up as the mint does, then 2% more. The mint keeps overpayment and refunds underpayment (and taken or reserved names) less 0.001 ZEC, and the screen says so. On testnet Zingo keeps no price, so the modal asks for it by the same Nym-only call.
- **Claim:** after one more check against a list under a minute old, Send gets one ordinary payment: to the published treasury, that amount, memo `ZNS:claim:<term>:<name>:<address>` (the mint's exact format, read from its parser). The user reviews and sends it like any payment, over Nym. The modal refuses while Send holds another payment, so a claim is never mixed into it.
- **Tests:** 25 on the rules (every price row, rounding, memo, every term parses as the mint's `Term`, checks) and 11 on the screen (exact treasury/amount/memo handed to Send, a name taken in the last minute caught, no list is never "free", no price, Send busy, only the local list and the treasury constant asked).

## 7. On Zingo's new Nym client (Track B)

Zingo PC's `dev` branch now runs Nym inside the wallet (zingolib `a71bd053d`, `NetworkAccess`), and has no HTTP-over-Nym method at all, while it still looks names up over the normal internet with `zcashname-sdk`.

- **zingolib** (`aaronamire/zingolib`, branch `feat/zns-post-nym4`): `NetworkAccess::post_json(url, json_body, deadline, body_limit)` beside `get()`. Both go through one `send()`, and `fetch()` now takes the request and its body limit. Each call takes a **fresh Nym exit**, so the list download no longer shares an exit with the wallet's other traffic. Refused with the mixnet off, and before any request for a non-https URL, a zero deadline or a limit over 4 MiB. hyper follows no redirects. `LightClient::mixnet_access()` hands out an owned clone of the session's access, so the wallet lock is released before the request; the price fetch uses it too.
- **Zingo PC** (branch `feat/zns-over-nym4`, from current `dev`): native `mixnet_post_json` takes that clone under the lock and posts after releasing it. Electron's `mixnetPost` reads the new client's status. Everything above the transport, the directory, screens and tests, is the same code.
- **Live on testnet** (`evidence/track-b.md`): names over the in-wallet client, mixnet off refuses with no download, a wallet save doesn't wait for a list download, and `privatenamesdemo.zec` was claimed with Get a name.

## What the ZNS server sees now

Only that some Nym exit downloaded the public list, a few times an hour. Not a name, not an address, not the user's IP.
