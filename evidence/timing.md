# Timing: ZNS list downloads over Nym, through the app

Machine: the dev Linux box (4 cores, 7 GB RAM, a slow link: a tiny clearnet request took 7.9 s at the time of series 3). Zingo PC dev build, testnet wallet, Track A (`nym-proxy`). Each run forced a download with the pre-payment rule (list older than 60 s). Times are the native `mixnet_post_json` round trip.

Earlier, curl through the same proxy (phase 0): testnet 3,453 bytes in 4.5, 6.4 and 11.8 s, mainnet 140,500 bytes in 13.6 s. 3 of 3 ok.

The "successful downloads" column also counts the background warm-up download made just before each series, so it can hold one more value than the Ok column.

| Series | Build | Runs | Ok | Failures | Successful downloads (s) | Median | Slowest |
|---|---|---|---|---|---|---|---|
| 1, 15:02 to 15:13 UTC | 10 s connect bound (before fix) | 10 | 3 | network 7 | 2.6, 3.0, 14.7, 19.9 | 8.9 s | 19.9 s |
| 2, 15:17 to 15:29 UTC | connect may use the whole deadline | 9 | 6 | network 1, mixnet-not-ready 2 | 2.8, 11.6, 12.9, 14.3, 17.5, 34.1 | 13.6 s | 34.1 s |
| 3, 15:41 to 16:03 UTC | same as 2, testnet and mainnet alternating | 15 | 0 | network 14, mixnet-not-ready 1 |  | - | - |

**What the numbers say.**

- Every failure in series 1 was the 10 s connect timeout in zingolib (`FETCH_CONNECT_TIMEOUT`, sized for the price GET). Our fork lets a POST connect for its whole deadline (zingolib `57335e9f3`). Success went from 3/10 to 6 of the 7 runs where the mixnet was up.
- In series 2 the mixnet itself died for two runs (the wallet's own indexer link failed with a TLS EOF). Lookups answered `mixnet-not-ready`. No fallback.
- In series 3 the Nym tunnel carried nothing for any host while Zingo still reported it ready. curl through the same proxy also timed out after 60 s for `light.zcash.me`, `main.zcashnames.com` and `testnet.zec.rocks`, and the app's own "restart mixnet" did not help. Every lookup answered "Could not load names right now". This is a transport outage, not our code, and it shows that failure stays closed.
- A typed name normally doesn't wait for any of this: main keeps the list loaded in the background (every 3 min plus jitter, retrying with backoff), so lookups are answered from memory in under 1 ms. Only a cold start or a pre-payment check of a list older than 60 s waits for Nym.

Raw data: `timing-before-connect-fix.jsonl`, `timing-after-connect-fix-series1.jsonl`, `timing-series2.jsonl`. `timing-attempt1-failed.jsonl` is an earlier run whose error text was not yet recorded.
