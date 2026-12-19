# Get a name: claiming a Zcash Name from Zingo (live)

Sat 19 Dec 2026. Added after the opening: zingo-pc commits `ce1599d3` and `1bb9e0f9`. Challenge idea 4, "in-app name registration".

## How it works

Receive, on a unified address: **Get a name**.

1. The user types a name. Whether it is free is answered from the list already downloaded over Nym. **Typing sends nothing.** Asking a server "is alice free?" would tell it which name this user wants, before they've bought it.
2. The price follows the mint's own table (`zcashme/zns-mint`, `mint/src/treasury/pricing.rs`): dollars per year by length, $18 for 10 characters or more, four years' worth for "forever". The dollar rate is the ZEC price Zingo already fetches over Nym. Whole zatoshis per dollar are rounded up, as the mint does, then 2% is added for the mint's rate being a little different. The mint keeps overpayment and refunds underpayment less 0.001, so the margin is kept small and the screen says all of this.
3. **Review in Send** checks the name once more against a list under a minute old, then hands Send an ordinary payment: to the published treasury, the amount, and the memo `ZNS:claim:<term>:<name>:<address>`. The user reviews and sends it like any payment, over Nym.

Refusals: the name is taken, the list is unavailable (never shown as "free"), there's no price, Send already holds another payment (a claim is never mixed into it), a non-unified address, or a memo over 512 bytes.

On testnet Zingo keeps no ZEC price (TAZ has none), but the mint prices testnet claims at the real ZEC rate. So the modal asks for the price itself, through Zingo's own Nym-only price call.

## Live, Zingo PC (Track A build), testnet, mixnet on

| UTC | What the app showed |
|---|---|
| 08:23 | Get a name, typed `privatenamesdemo`: "privatenamesdemo.zec is free." Price "unknown": the wallet keeps no price on testnet. Review disabled, as designed. Led to the testnet price fix. |
| 08:27 | After the fix: "privatenamesdemo.zec is free. 0.02693394 TAZ · $18". Review enabled. |
| 08:28 | Review in Send. Send filled: recipient `utest1tquw9k…` (the treasury), amount 0.02693394, memo `ZNS:claim:1y:privatenamesdemo:utest14gjfze…`, "This send will travel over the Nym mixnet." |
| 08:28 | Confirm Transaction: 1 recipient, the claim memo, route Nym mixnet, total 0.02695394 TAZ. |
| 08:5x | A page reload (our own file edit, mid-send) had emptied Send. One retry filled it again; the next was refused because Send already held that claim ("Send has a payment in progress"). No claim was doubled. |
| 09:18 | Fresh app: "0.02679367 TAZ · $18" at the current rate; Send and confirm as above. |

Every confirm went as far as "Sending it through NYM" and waited there. **The cause was our test setup, not the feature or Nym:** after Confirm & send, Zingo asks "Authorize transaction?" in a separate native dialog (`guardedSpend` → `confirmPresence`). This run was on a headless display, where nobody saw or clicked it, so the send waited. `PROGRESS.md` already records this gotcha from the first payment, and `payment.md` step 3 shows it being clicked. A user at the screen sees the dialog at once. I first misread it as a Nym stall, because the CPU sat idle while the send waited.

Separately, from about 09:30 UTC the Nym proxy stopped carrying traffic for a while: curl through it to `testnet.zec.rocks` and `light.zcash.me` timed out after 90 s, and the app's pre-payment list download timed out after 30 s and reported `network` ("could not load names"), not "not found", as designed.

The wallet stored no transaction from these runs, and the balance stayed 0.0899 TAZ, so nothing was paid or doubled.

## Live, the claim paid (Zingo PC on Zingo's in-wallet Nym client, testnet)

Run in the Track B build (`aaronamire/zingo-pc@d9aa73f2`, see `track-b.md`), on a copy of the same testnet wallet. The Get a name code is the same as on Track A.

| UTC | What happened |
|---|---|
| 10:33 | A fresh list said `privatenamesdemo` is not found. Get a name: "privatenamesdemo.zec is free." Review disabled: "Send has a payment in progress". Correct: our own earlier name-typing test had left a name in Send. |
| 10:36:04 | After an app restart, with Send empty: "privatenamesdemo.zec is free. 0.02716693 TAZ · $18". |
| 10:36:07 | Review in Send: one row, amount 0.02716693, memo `ZNS:claim:1y:privatenamesdemo:utest14gjfze…`. |
| 10:36:08 | Confirm Transaction: recipient `utest1tquw...l0sua09s0r` (the published testnet treasury), the claim memo, privacy Private, fee 0.00002 TAZ, route Nym mixnet, total 0.02718693 TAZ. Confirm & send. |
| 10:36:13 | "Authorize transaction?" appeared on the display (screenshot below). Clicked Authorize. |
| 10:36:35 | "Sending it through NYM". |
| 10:37:13 | "In the mempool". TXID `1182dd76af44332203169fee198db23445f10a28f41ac0b15fa3b82391bbea06`. Mined at block 4,762,108. |
| 10:37 | The mint's reply arrived in the wallet as a memo: "Thanks for claiming privatenamesdemo.zec! Your name is registered until 19 Dec 2…" (txid `bd116f24…384a9a`, block 4,762,109). |
| 10:37:56 | The next list downloaded over Nym had 16 names (15 before). `privatenamesdemo` now resolves to our address (`utest14gjfze…`). |

About 1 minute 50 seconds from Confirm to a name that resolves. No server was asked about the name before the claim payment, which carries it inside a shielded memo.

Screenshot at the authorization step: `screens/claim-authorize.png`. The DevTools panel in it is the dev build's.

## Tests

- `src/utils/znsClaim.test.ts`, 25 tests: price table for every length, years and forever, zatoshi rounding as the mint does it, our live claim's price, memo shape, every offered term parses as the mint's `Term`, name/address/chain checks, memo length.
- `src/components/receive/components/ClaimNameModal.test.tsx`, 11 tests: free name to Send with exact treasury, amount and memo; forever; taken; taken in the last minute (caught by the recheck, nothing sent); list unavailable is never "free"; no price; Send busy; bad name asks nothing; testnet price over the Nym-only call; only the treasury constant and the local list are asked of main.
