# Draft pull request for zingolabs/zingolib

For Aaron to open (our project rules leave PRs on other people's repos to a human). Open it as a **draft** from `aaronamire/zingolib:feat/zns-over-mixnet` into `zingolabs/zingolib:dev`. First drop the fork-only workflow `.github/workflows/zns-post-over-mixnet.yaml` and rebase onto current `dev`. The branch is based on `1b088d2c`, the commit Zingo PC pins, which is older than `dev`. Expect conflicts with the Nym 4 work.

---

**Title:** feat(netutils, zingolib): POST a JSON body over the mixnet, with an owned route

**Body:**

Zingo PC PR #439 says routing Zcash Names lookups over the mixnet "belongs in zingolib" and is "to follow". This is that piece, for the SOCKS5 (`nym-proxy`) transport Zingo PC ships today.

ZNS speaks JSON-RPC, which needs a POST, and the mixnet fetch could only GET.

**What changes**

- `zl-netutils` (`socks5_fetch.rs`): `GetRequest` becomes `HttpRequest` with an optional JSON body. `None` sends the same GET as before. `Some` sends a POST with `content-type: application/json` and **no redirects** (a redirect must not carry the body to another host). New `ConduitDial::post_json_response`, sharing one private `response()` with `fetch_response`.
- `zingolib` (`mixnet/fetch.rs`): `fetch_url` takes a `FetchRequest`. `FetchRequest::check` holds the refusals that need no route (exit-policy URL, zero timeout, body limit over `POST_BODY_LIMIT_MAX` = 4 MiB, the ZNS server's own maximum). GET keeps its 1 MiB limit and 10 s connect bound. A POST may connect for its whole deadline, because through the mixnet the SOCKS5 and TLS handshakes alone often pass 10 s (measured: 7 of 10 list downloads failed at the 10 s bound).
- `zingolib` (`lightclient/mixnet.rs`): `LightClient::mixnet_poster()` returns a `MixnetPoster` that owns its route (`Arc` of the exit pools plus the session conduit). A caller holding the wallet behind a lock can take the poster, release the lock, and then make the request. `fetch_over_mixnet` goes through the same path, with its refusals still before the route.

**Why the owned route.** Zingo PC's `mixnet_fetch` holds the wallet's read lock for the whole network call. Measured in Zingo PC: saving the wallet waited 1,194 ms behind a mixnet GET, but returned in 129 ms during a POST made through `MixnetPoster`.

**Tests.**
- netutils: the POST carries its body and content type; the GET stays bodyless; a 307 is not followed (removing the redirect policy fails this test); an over-limit reply is refused.
- zingolib: the POST is mixnet-only (no poster when unattached or switched off, even under the nakednet send policy); the `check` refusals.

**Scope.** Track A only. The in-process Nym client on `dev` would take a `post_json()` beside `NetworkAccess::get()`, sharing `fetch()`, plus a clone of the access the wallet hands out. That would be a follow-up.

**AI disclosure** (per `AI_POLICY.md`): written with Claude Code (Anthropic). Reviewed by me; I can explain every line.

Live use: https://github.com/aaronamire/zingo-pc/tree/feat/zns-over-mixnet (Zingo PC side, built for Zcash Build Weekend Kazakhstan).
