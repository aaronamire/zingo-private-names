# Draft pull requests for Zingo

For Aaron to open (our project rules leave PRs on other people's repos to a human). Open both as **drafts**.

The first is the one that matters: it targets the Nym client Zingo uses now, applies to current `dev` with no rebase, and is small. The Track A change (SOCKS5 `nym-proxy`) is in the second section, for reference. Zingo PC `dev` no longer uses that transport.

---

## 1. zingolib: `aaronamire/zingolib:feat/zns-post-nym4` into `zingolabs/zingolib:dev`

One commit on `a71bd053d` (the commit Zingo PC `dev` pins), 4 files, about 220 lines with tests. No fork-only files to drop.

**Title:** feat(netutils): NetworkAccess::post_json through a fresh Nym exit

**Body:**

Zingo PC PR #439 says routing Zcash Names lookups over the mixnet "belongs in zingolib" and is "to follow". This is the zingolib piece for the in-process Nym client.

Zcash Names speaks JSON-RPC, which needs a POST. `NetworkAccess` has only `get()`, so Zingo PC still resolves names with `zcashname-sdk` over the normal internet, from the user's IP, seconds before a payment that then goes out over Nym.

**What changes**

- `NetworkAccess::post_json(url, json_body, deadline, body_limit)`, beside `get()`. Both go through one private `send()`, so a POST takes the same route a GET does: a fresh Nym exit per call, and `SenderExposed` with the mixnet off. `fetch()` now takes the request and its body limit instead of building a GET itself.
- Refused before any request: a non-https URL (`NotHttps`, as `get()`), a zero deadline (`ZeroDeadline`), a body limit over `POST_BODY_LIMIT_MAX` = 4 MiB, the Zcash Names resolver's own response limit (`BodyLimitTooLarge`).
- The request carries `content-type: application/json`. hyper's client follows no redirect, so a POST can't be sent on to another host.
- `LightClient::mixnet_access()` returns an owned clone of the session's `NetworkAccess`: `Offline` with no session, `GetClientError::MixnetOff` with the mixnet off. A host holding the client behind a lock can take it, release the lock, and then make the request. (Zingo PC's `zec_price_over_mixnet` holds the read lock across the price fetch today; measured on the older transport, a wallet save waited 1,194 ms behind a mixnet GET.) `update_current_price` now uses it, keeping its `PriceError::SenderExposed`.

**Tests**
- the request's method, body and content type;
- the four refusals, with no network;
- an offline client hands out no access;
- live: a POST to the Zcash Names testnet resolver through Nym. 8 of 8 crossed Nym in one series (21 to 35 s each including Nym start-up). One of those 8 failed an assertion we then removed: the resolver said `synced: false` for a moment between blocks. The test now checks the answer is the registry's, not the server's momentary sync state.
- `cargo fmt --check`; `cargo clippy -p zingolib -p zingolib-cli --features nym --all-targets -D warnings` and the same for `zl-netutils`: clean.
- `dupes-gate` (cargo-dupes 0.2.1): passed, 0 exact groups, no stale entries.
- Used end to end by Zingo PC on `dev` (`aaronamire/zingo-pc@d9aa73f2`): names over the in-wallet client, mixnet off refusing, and a wallet save not waiting on a download, live on testnet.

**Use:** Zingo PC `aaronamire/zingo-pc:feat/zns-over-nym4` (from current `dev`) downloads the whole name list with one fixed request through this, and answers lookups locally. That would be a separate Zingo PC PR.

**AI disclosure** (per `AI_POLICY.md`): written with Claude Code (Anthropic). Reviewed by me; I can explain every line.

---

## 2. For reference: the Track A change

`aaronamire/zingolib:feat/zns-over-mixnet`, on `1b088d2c` (what Zingo PC 3.1.1 ships). POST over the SOCKS5 `nym-proxy` transport (`socks5_fetch.rs` `HttpRequest` with an optional JSON body, no redirects; `FetchRequest::check`; an owned `MixnetPoster`). Zingo PC `dev` has since removed that transport (PR #531), so this would only matter for a 3.1.x maintenance release. Drop the fork-only workflow `.github/workflows/zns-post-over-mixnet.yaml` before opening it.
