# Demo and video script

For whoever records the video (3 minutes at most). Every step below has been done for real on testnet; the evidence files say when.

## Before recording (about 30 minutes)

1. **A machine with the build** (README section 4) and a real screen. Screen recorder of your choice.
2. **A testnet wallet with coins.** 0.01 TAZ is plenty. The Valar faucet (https://faucet.testnet.valargroup.dev) pays 0.125 TAZ to a unified address, once a day per IP.
3. **Server:** Settings > Server > List > `https://testnet.zec.rocks:443`. Zingo's "auto" pick once landed on a testnet server ~7,800 blocks behind, and then nothing can be sent.
4. **Mixnet ready** in the sidebar, and the wallet synced.
5. **For the capture scene:** a second terminal with tshark (needs root), and the stock app ready to start (a checkout of `zingolabs/zingo-pc` at `a300dab3` with `yarn setup && yarn neon`; or skip the live capture and show `evidence/capture.md`).
6. **For the History scene:** no saved contact for `amsterdam.zec` (delete it in Address Book if it's there), and one earlier payment to `amsterdam.zec`.
7. Close everything personal on screen. **Never show the seed, a viewing key, or your own receive address.**

## Scenes

| Time | Scene | What to do | What to say (roughly) |
|---|---|---|---|
| 0:00 | The problem | Show the Send screen. | "Zingo sends payments through the Nym mixnet to hide your IP. But when you type a name, the lookup goes straight to the name server from your IP, seconds before you pay." |
| 0:20 | Stock Zingo leaks | Start the capture: `sudo tshark -i any -f "udp port 53 or tcp port 443" -Y 'dns.qry.name contains "zcash" or tls.handshake.extensions_server_name contains "zcash"'`. In **stock** Zingo PC type `amsterdam` in Send. | "Stock Zingo: the capture shows our machine asking light.zcash.me. The server learns who is about to pay amsterdam." |
| 0:50 | Ours doesn't | Same capture, **our** build, type `amsterdam`. Nothing appears; the address shows at once. | "Ours downloads the whole public name list over Nym, with the same request for every user, and looks names up on this machine. Nothing appears." |
| 1:20 | Pay the name | Pick `amsterdam.zec`, 0.001 TAZ, Review & send. Point at "ZNS re-check: confirmed that the name still resolves to this exact address before signing." and "Route: Nym mixnet". Confirm. | "Before paying we check the name against a list less than a minute old. The payment goes out over Nym." |
| 1:45 | History | Open History. Point at `ZNS: amsterdam.zec · utest15w…` and open the row: "not proof of identity". | "History names the payment from the same local list, with no request. It shows the address too, because anyone can register a name pointing at any address." |
| 2:00 | A name that moved | Only on the wallet that holds the contact "Private Names Test" (our dev wallet): paste that contact's saved address in Send (keep the recipient field out of frame: it is the wallet's own address), 0.001, Review & send. The dialog says "privatenamestest.zec points to a new address" and shows both addresses. Cancel. On any other wallet, show `evidence/name-moved.md` instead. | "If a name moves, the wallet says so before you sign, instead of paying an old address. We registered a testnet name and moved it to show this." |
| 2:15 | Fail closed | Settings > Manage Nym > off. Type `amsterdam` in Send: "Names are unavailable while the Nym mixnet is off." | "If the mixnet is off, names refuse. There is no fallback to the normal internet." |
| 2:30 | Tests and honesty | Show the CI badges in the README, then the "Not solved" list. | "2,233 JS and 176 Rust tests, CI on every push. What we don't solve: the server could lie about the list, and wallet sync still uses the normal internet. That's in the README." |

## If something goes wrong while recording

- "Names need the Nym mixnet, which is still connecting": wait for "Mixnet ready" in the sidebar.
- "Could not load names right now": Nym carried nothing for a moment. Wait a minute and type again. This is the fail-closed path working; it never falls back.
- "Available 0 TAZ" with a sync message about being ahead of the chain: step 3 above.
- On Linux without a polkit agent, Zingo asks "Authorize transaction?" in a small window, which can open behind the main one. Click Authorize.
