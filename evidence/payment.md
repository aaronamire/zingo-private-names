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
