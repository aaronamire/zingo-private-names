# Testnet payment to a name, and the name in History

Sat 19 Dec 2026, Zingo PC `feat/zns-over-mixnet`, testnet wallet "Wallet 1", Nym mixnet on and ready.

## Funding

- Faucet: Valar (`faucet.testnet.valargroup.dev`), 0.125 TAZ.
- Txid `fe0c3230d6e2e04d68a2c92151ee946cb6c1488b814aa527bb71f734b1432b6f`, confirmed in block 4,759,949 as an Ironwood note.
- An earlier claim at fauzec.com never arrived. Its own API showed why: `/api/v1/faucet-status` reported `chain_tip_height` 4,751,152 while the network was at 4,759,923. Its node was about 8,800 blocks behind, so whatever it builds expires before it can be mined.

## The payment (phase 3)

The address book held the contact "Amsterdam (amsterdam.zec)": an old-style contact stored as the name `amsterdam.zec`, which the startup migration moved to the name's address 30 s after the mixnet became ready (zingo-pc `8247ef0e`).

1. **Send screen.** Recipient: the contact's address. Shown as "Contact · Amsterdam (amsterdam.zec)". Amount 0.001 TAZ, fee 0.00002 TAZ, "This send will travel over the Nym mixnet."
2. **Review & send** (19:37:51 UTC) ran the pre-payment check. The list was older than 60 s, so main downloaded it again over Nym, with the fixed body:
   ```
   [zns] test: loading 11 names 3453 bytes
   [zns] test: ready 11 names 3453 bytes
   ```
   The dialog opened 3.0 s after the click. `amsterdam.zec` still pointed to the saved address, so no warning was shown.
3. **Confirm & send.** Zingo asked "Authorize transaction?" (its device-auth fallback when polkit's action isn't installed, as in a dev build). This run was headless, so the dialog sat unseen until it was clicked at 19:54:28 UTC. A user sees it at once.
4. Zingo sent the transaction through Nym: `transmitted`, then `mempool` 14 s later.

**Txid `7d55fe900e36919f525a74fbd172fd824e551c92ac5cc5513ee2f3b4560bb04f`**, 0.001 TAZ, fee 0.00002 TAZ, Ironwood to Ironwood, **confirmed in block 4,760,003**.

## History (phase 4)

| State | The sent row shows | Screenshot |
|---|---|---|
| Contact saved | `Amsterdam (amsterdam.zec)`: the contact label wins | `screens/history-contact-wins.png` |
| Contact removed, page reloaded | `ZNS: amsterdam.zec · utest15w…puv3vty7`: the name, from the local list, and the short address | `screens/history-zns-label.png` |
| Detail panel, contact removed | `ZNS  amsterdam.zec · not proof of identity`, under the full address | `screens/history-zns-detail.png` |

- The received row shows only its txid: a shielded payment does not say who sent it, so nothing is guessed.
- History search for `amsterdam` finds the payment. A made-up name finds nothing.
- No request was made to label the row: the names come from the list main already holds.

## Re-test with the final build (Sat 19 Dec 2026, about 04:55 to 05:00 UTC)

After the zingolib fix (`1e6b01c5`), the native addon was rebuilt from the public fork at that exact commit (`yarn neon`, no local patch), and everything was run again in the app:

| Check | Result |
|---|---|
| Wallet after re-sync | Both earlier transactions confirmed (received `fe0c3230…` at 4,759,949, sent `7d55fe90…` at 4,760,003). Balance 0.12398 TAZ = 0.125 − 0.001 − 0.00002 |
| Testnet list over Nym | 11 names, 3,453 bytes, 2.8 to 3.2 s |
| Mainnet list over Nym | 439 names, 140,500 bytes, 5.0 s; `101` resolves |
| Unknown name | "No one has this name yet. Check the spelling." (now from the translation files) |
| Mixnet off | Every lookup, the pre-payment check and history names refuse with `mixnet-off`. No download in 20 s. On again: names back within 20 s |
| **Payment by typing the name** | Typed `amsterdam` in Send, picked `amsterdam.zec`, 0.001 TAZ. Review & send downloaded a fresh list over Nym; the dialog said "ZNS re-check: confirmed that the name still resolves to this exact address before signing." Route: Nym mixnet. **Txid `b4b47eee84cf29588ba553809507a38c56e8e2bfb1d3be52ecbe99501f3138a6`, confirmed in block 4,761,276** |

**Not our bug, but it blocked sending until fixed:** on start, Zingo's "auto" server mode had picked `zcash.mysideoftheweb.com:19067`, which was stuck at block 4,753,470, about 7,800 blocks behind. The wallet stopped syncing ("wallet height 4760113 is more than 1000 blocks ahead of best chain height 4753470") and showed 0 TAZ available. Switching the server to `testnet.zec.rocks:443` (Settings > Server > List) fixed it in seconds. Stock Zingo's auto pick does not check how far behind a server is.

## Third payment, recorded for the demo video (Sat 19 Dec 2026, about 11:17 to 11:19 UTC)

Our build (zingo-pc `b741cf62`, Track A), testnet, mixnet on. Typed `almatymeetup`, picked `almatymeetup.zec` (not a contact), 0.001 TAZ. The confirm dialog said "ZNS re-check: confirmed that the name still resolves to this exact address before signing." and "Route: Nym mixnet". After Authorize, "Sending it through NYM" took about 37 s, then "In the mempool".

- txid `82df96f7188e3f103d4194b31bee76084826dfb415eec2d91d12bb9a1ea93879`
- History then showed `ZNS: almatymeetup.zec +1 · utest1ht…zs9d67sc`. The `+1` is `almatyvoter.zec`, which points at the same address; the drawer lists both and says "not proof of identity".
- A connection monitor (`ss`, no root) ran during the whole scene: Zingo opened 0 connections to a ZNS server; its list refresh and the send went to the local Nym proxy only.
