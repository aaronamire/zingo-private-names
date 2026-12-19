# Server identity check (live)

Sat 19 Dec 2026. Added after the opening: zingo-pc commits `11607032` and `1bb9e0f9`.

## What it does

Every list download now sends a second fixed request next to the list:

```json
{"jsonrpc":"2.0","id":1,"method":"status","params":{}}
```

It is the same for every user, like the list request, so it reveals nothing. The two go out side by side, so the check adds no round trip. The list is used only if the server:

- reports the viewing key and treasury address published in the ZNS SDK (`zcashme/zns-resolver`, `sdk/rust/src/networks.rs` at `b5a1ccb7`), and
- says it is synced. A server behind the chain could miss a name's latest move, and the pre-payment check depends on the list.

A refused server is "unavailable", never "not found", so a refusal can't block a payment to a saved contact (CLAUDE.md issue 6). On mainnet the directory moves on to the second server.

What this catches: a wrong server, a stale copy, a misconfigured mirror. What it doesn't: a ZNS server that lies about its own key. It reports the key itself. The README says so.

## Live: every endpoint reports the published registry

From this machine over the normal internet, 07:4x UTC, comparing only public values:

| Endpoint | viewing key (start) | treasury (start) | synced |
|---|---|---|---|
| `https://main.zcashnames.com` | `uview1209ld9y4…` | `u1f68wxdxsrs…` | true, 3,692,424 |
| `https://light.zcash.me/zns-mainnet` | `uview1209ld9y4…` | `u1f68wxdxsrs…` | true, 3,692,424 |
| `https://light.zcash.me/zns-testnet` | `uviewtest1gkq7…` | `utest1tquw9k…` | true, 4,761,566 |

All three equal the SDK's published values in full.

## Live: in the app, over Nym

Zingo PC (Track A build), testnet wallet, mixnet on. `zns:state` after the first download:

```
08:21:49 UTC  phase ready, 13 names, list 4,033 bytes, server synced at 4,761,785
recent downloads: status 808 bytes in 3.2 s, list 4,033 bytes in 3.5 s (side by side)
```

After restarting with the resync fix (09:02 UTC): 14 names, synced at 4,761,866; status 808 bytes in 3.5 s, list 4,320 bytes in 3.8 s.

## A finding: servers are briefly "not synced" between blocks

In a series of live POSTs through Nym (see `track-b.md`), one `status` reply in nine said `"synced": false` (height 4,761,799). The next request seconds later said true. The resolver reports itself behind for a few seconds while it takes in a new block.

A strict check would then fail a download for no good reason and, before a payment, show "could not check". So when a server says it is not synced, the directory waits 4 s and asks **both** requests again, once. The list fetched while the server was behind is never the one used. If it is still behind, the download fails as before.

## Tests

`src/utils/znsDirectory.test.js`, 11 of 53 tests on this:

- a list is used only from a server that reports the published registry and is synced
- refused: another viewing key, another treasury, no viewing key, not synced
- a refused identity keeps the list held before
- mainnet moves on to its second server when the first one's identity is wrong
- a failed identity request fails the download
- a server unsynced for a moment is asked again, and the second list is the one used
- a server that stays behind is refused after one more try
- no time left for the pause: no second try
- the privacy test now also checks every `status` request is byte-for-byte the fixed body
