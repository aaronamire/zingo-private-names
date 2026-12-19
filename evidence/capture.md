# Network capture: stock Zingo PC vs ours, typing ZNS names

Recorded 18 Dec 2026 with `tshark -p -i any -f 'udp port 53 or tcp'` (TShark 4.7.2) on the dev machine, while each build ran with the **same testnet wallet**, the Nym mixnet **on and ready**, and the same scripted steps:

1. Type `amsterdam` into Send's recipient field, one key every 180 ms. Wait for the result.
2. Wait 62 s (so our list is older than the 60 s pre-payment limit), then ask for `almatyvoter` the way the pre-payment check does.
3. Type `almatymeetup`.

- **Stock**: zingo-pc `a300dab3` JavaScript, with `zcashname-sdk` 0.12.0 as locked at that commit. It reused our compiled native addon and nym-proxy (one extra method, unused by stock; the stock ZNS path is pure JS in Electron main and never touches the addon).
- **Ours**: zingo-pc `feat/zns-over-mixnet` (mvp).

The capture saw the whole machine. Below, only DNS questions and TLS server names that matter here are listed. Traffic from other programs on the machine is left out. The raw captures are not published for that reason.

## Stock: every lookup goes to the ZNS server from this machine

Scenario output:
```
start 2026-12-18T18:13:29Z
{"typed":"amsterdam","ms_after_typing":2502,"shown":"To | amsterdam.zec | Not in your contacts · utest1...v3vty7 | Amount | TAZ | Available | 0 TAZ | Memo | Memos only for Unified or Sapling addresses"}
{"step":"pre-payment lookup of almatyvoter","ms":1284,"result":{"ok":true,"address":"utest1ht8rwfa5jrac5j3yth40n64wlfhm45xnyxhnfgtxv2a6cz2yd3k0cpsupj83qael3zhm7avqtjcrrxkcm378p6xfd5jqav2hzs9d67sc"}}
{"typed":"almatymeetup","ms_after_typing":2002,"shown":"To | almatymeetup.zec | Not in your contacts · utest1...9d67sc | Amount | TAZ | Available | 0 TAZ | Memo | Memos only for Unified or Sapling addresses"}
end 2026-12-18T18:15:09Z
```

Every DNS question for, and TLS ClientHello to, a ZNS host:
```
18:13:34.579  DNS question  light.zcash.me (type 1)  left the machine
18:13:34.579  DNS question  light.zcash.me (type 28)  left the machine
18:13:34.731  TLS hello     SNI light.zcash.me  left the machine
18:13:34.731  TLS hello     SNI light.zcash.me  left the machine
18:14:38.349  DNS question  light.zcash.me (type 1)  left the machine
18:14:38.349  DNS question  light.zcash.me (type 28)  left the machine
18:14:38.350  TLS hello     SNI light.zcash.me  left the machine
18:14:38.350  TLS hello     SNI light.zcash.me  left the machine
18:14:47.925  DNS question  light.zcash.me (type 1)  left the machine
18:14:47.925  DNS question  light.zcash.me (type 28)  left the machine
18:14:47.928  TLS hello     SNI light.zcash.me  left the machine
18:14:47.928  TLS hello     SNI light.zcash.me  left the machine
```

Three lookups, three DNS questions (A and AAAA) and three TLS connections to `light.zcash.me`, each within a second of the typing or the check. Each TLS hello shows twice because this machine's VPN re-opens every connection from its own port. The names themselves are inside TLS, so the capture can't show them. The ZNS server receives them, with this machine's IP (or here, its VPN's).

## Ours: no ZNS host on the network at all

Scenario output (the pre-payment step took 1,987 ms because it downloaded the whole list again over Nym):
```
start 2026-12-18T18:06:17Z
{"typed":"amsterdam","ms_after_typing":1001,"shown":"To | amsterdam.zec | Not in your contacts · utest1...v3vty7 | Amount | TAZ | Available | 0 TAZ | Memo | Memos only for Unified or Sapling addresses"}
{"step":"pre-payment lookup of almatyvoter","ms":1987,"result":{"ok":true,"address":"utest1ht8rwfa5jrac5j3yth40n64wlfhm45xnyxhnfgtxv2a6cz2yd3k0cpsupj83qael3zhm7avqtjcrrxkcm378p6xfd5jqav2hzs9d67sc"}}
{"typed":"almatymeetup","ms_after_typing":1001,"shown":"To | almatymeetup.zec | Not in your contacts · utest1...9d67sc | Amount | TAZ | Available | 0 TAZ | Memo | Memos only for Unified or Sapling addresses"}
end 2026-12-18T18:07:54Z
```

DNS questions for a ZNS host: **0**.

Off-loopback packets containing `zcash.me`, `zcashnames`, `amsterdam` or `almaty`, or a TLS server name or DNS question with `zcash`: **0** of 68129 packets.

The only place `light.zcash.me` appears is **on loopback**, at the download:
```
18:07:23.311  127.0.0.1 -> 127.0.0.1:43907  SOCKS5 CONNECT naming the host (socks5h)
18:07:23.311  127.0.0.1 -> 127.0.0.1:43907  TLS hello SNI light.zcash.me inside the SOCKS5 tunnel
```
`127.0.0.1:43907` was the local `nym-proxy` SOCKS5 port in that session (`mixnet:get-status` → `socks5_addr`). The app hands the request to the proxy by host name, the proxy sends it into the mixnet, and DNS and TCP for `light.zcash.me` happen at the Nym exit. Nothing about the name lookup reaches this machine's network.

## What still shows, in both builds

- `testnet.zec.rocks`: the wallet's own sync server. Zingo syncs over the normal internet by design. Not changed by this project.
- In ours, `validator.nymtech.net`: the Nym client fetching the network topology.

## Reproduce

```sh
sudo tshark -p -i any -f 'udp port 53 or tcp' -w - > run.pcapng   # while typing a name in Send
tshark -r run.pcapng -Y 'dns.qry.name contains "zcash" || tls.handshake.extensions_server_name contains "zcash"'
```

## Re-run with the final build (Sat 19 Dec 2026, 06:37 to 06:39 UTC)

Same tshark filter and the same three scripted steps, against the **final build from the clean clone** (zingo-pc `45c3957a`, native addon and nym-proxy built from `aaronamire/zingolib@1e6b01c5` in a fresh folder, see `clean-clone.md`). Same testnet wallet, mixnet ready. The pre-payment step took 2.45 s because it downloaded a fresh list over Nym during the capture.

```
start 2026-12-19T06:37:18Z
typed amsterdam     -> "Your contact Amsterdam (amsterdam.zec) · utest1...v3vty7"   (1.0 s after typing)
pre-payment almatyvoter -> ok, 2450 ms (fresh list over Nym)
typed almatymeetup  -> "Not in your contacts · utest1...9d67sc"   (1.0 s after typing)
end 2026-12-19T06:38:56Z
```

| | Whole capture | Off loopback (left the machine) |
|---|---|---|
| Packets | | 96,540 |
| DNS questions for a ZNS host | 0 | **0** |
| TLS server name of a ZNS host | 1 | **0** |
| Packets containing `zcash.me` / `zcashnames` | 2 / 0 | **0 / 0** |
| Packets containing `amsterdam` / `almatyvoter` / `almatymeetup` | 0 / 0 / 0 | **0 / 0 / 0** |
| Packets containing `"method":"resolve"` | 0 | **0** |

The two `zcash.me` packets are `127.0.0.1:58768 -> 127.0.0.1:36411` at 06:38:25: the SOCKS5 request and the TLS ClientHello handed to the local proxy. `ss` showed port 36411 is `nym-proxy`. From there it leaves as Nym traffic. Same result as the 18 Dec run with the earlier build.
