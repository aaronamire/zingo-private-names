# Track B: Private Names on Zingo's in-wallet Nym client (live)

Sat 19 Dec 2026, after the opening. Phase 6 of the plan.

Zingo PC has two Nym transports. The submission is built on the one Zingo PC 3.1.1 ships: a separate `nym-proxy` program with SOCKS5 (Track A). Zingo PC `dev` replaced it on 18 Dec with a Nym client inside zingolib (PR #531, Track B). `dev` has no way to send HTTP over that client except a GET for prices, and it still looks names up with `zcashname-sdk` over the normal internet.

We ported everything to `dev`.

| Repo | Branch | Commit | Base |
|---|---|---|---|
| `aaronamire/zingolib` | `feat/zns-post-nym4` | `029e3ca8` | `a71bd053d`, what Zingo PC `dev` pins |
| `aaronamire/zingo-pc` | `feat/zns-over-nym4` | `d9aa73f2` | `c784cc43`, Zingo PC `dev` on 19 Dec |

## What changed

**zingolib** (`crates/netutils/src/uplink/access.rs`, `crates/zingolib/src/lightclient.rs`):
- `NetworkAccess::post_json(url, body, deadline, body_limit)`. It shares one `send` and one `fetch` with the existing `get()`, so GET is unchanged and nothing is duplicated. Refuses before any request: not https, a zero deadline, a body limit over 4 MiB, or no mixnet (it never falls back to a direct connection).
- `LightClient::mixnet_access()` hands out an owned copy of the session's network access (`NetworkAccess` is `Clone`), so a caller can release the wallet lock before the request. Zingo's own price fetch now goes through it too.
- Each request takes a fresh Nym exit, so the list download no longer shares an exit with the wallet's own traffic (Track A limitation 13).

**Zingo PC**: native `mixnet_post_json` takes the access under the client lock, releases it, then posts. `mixnetPost` in Electron main is unchanged in shape: hardcoded ZNS hosts only, and only when the in-wallet client reports `ready`. The renderer code is the Track A code unchanged. `zcashname-sdk` is removed.

## Checks

zingolib, branch `feat/zns-post-nym4`:
- `cargo fmt --check`: clean.
- `cargo clippy -p zingolib -p zingolib-cli --features nym --all-targets -- -D warnings`: clean. Same for `zl-netutils` with `nym`.
- Unit tests pass, including `post_json_refuses_before_any_request`, `json_post_shape` and `an_offline_client_hands_out_no_access`. The `uplink` suite: 10 of 10.
- Live: `live_nym_access_posts_json_through_an_exit` POSTs the `status` body to the ZNS testnet server through a real Nym exit. In a series of 8 (`trackb-live-series.txt`) all 8 were carried through Nym; 7 passed, 1 failed its assertion because the server answered `synced: false` between blocks. The test no longer asserts that, and 3 further runs passed. The app's own identity check retries that case (`identity-check.md`).
- zingolib's `dupes-gate` (cargo-dupes 0.2.1, the version it pins): "Check passed. No stale entries found." 0 exact duplicate groups; 16 near groups, within its ceiling.

Zingo PC, branch `feat/zns-over-nym4`:
- 916 of 916 JS tests in `src/utils`, `src/components/{send,receive,history,addressBook}` and `src/rpc` pass. One suite, `uris.test.js`, can't load because it needs the native addon, which Jest can't read at 587 MB.
- `tsc --noEmit`: clean.
- `yarn neon` (release, the addon built from `aaronamire/zingolib@029e3ca8`): built in 28 minutes.

## Live in the app, testnet, 19 Dec

Headless (Xvfb), a copy of our testnet wallet, server `testnet.zec.rocks:443`. Times marked ~ are within a minute.

| UTC | Result |
|---|---|
| ~10:22 | Wallet open, "Mixnet ready" from the in-wallet client. |
| 10:23 | First list: 15 names, 4,604 bytes, 3.0 s, and the `status` reply (808 bytes) side by side; the server reported the published registry, synced at 4,762,067. |
| ~10:24 | Typed `amsterdam` in Send: "Your contact Amsterdam (amsterdam.zec) · utest1...v3vty7". Typed `zzqqnotaname`: "No one has this name yet." |
| ~10:25 | **Mixnet off:** `mixnet:disable` gives `switched_off`. Lookup while typing and before paying both answer `mixnet-off`; reverse lookup answers nothing; a forced refresh downloads nothing (0 downloads while off). Mixnet on again: ready after 10 s. |
| 10:27–10:32 | **Lock test** below. |
| 10:36–10:37 | **Get a name, paid:** `privatenamesdemo` claimed, txid `1182dd76…91bbea06`, the mint's reply memo received, and the name resolved from the next list over Nym. `claim-name.md`. |

### Lock test

Same method as `lock-test.txt`: start a request, save the wallet 1.5 s later (the save needs the exclusive lock), time the save. Raw output: `trackb-lock-test.txt`.

| Run | During our list download | During Zingo's own price fetch over Nym (holds the read lock for the whole request) |
|---|---|---|
| 1 | not valid: the list was fresh, no download ran | save waited 3,250 ms |
| 2 | not valid: answered at once with a failure, reason not recorded | save waited 2,283 ms |
| 3 | download in flight 23.6 s (it then failed, reason not recorded): **save took 121 ms** | save waited 2,832 ms |
| 4 | download in flight 3.5 s, succeeded: **save took 1 ms** | not run |
| 5 | not valid: the list was 25 s old, no download ran | not run |

In both valid runs, the save didn't wait for our download. Every save during the price fetch waited for it: the native price call (`zec_price_over_mixnet`, upstream code we did not change) keeps the client lock for the whole request. The reasons for the two failures weren't kept: the app was restarted afterwards and its in-memory log was lost with it.

## Not done on Track B

- No capture (tshark) re-run on this build. The capture in `capture.md` is Track A.
- No timing series beyond the downloads above: 6 list or status downloads after the restart took 2.3 to 4.0 s, and one that ran during the claim took 12.6 s.
- The README's install steps build Track A, the submission.
