# A name that moved, caught before paying (live, testnet)

Sat 19 Dec 2026, 05:24 to 05:36 UTC. Zingo PC `feat/zns-over-mixnet` (native addon built from `aaronamire/zingolib@1e6b01c5`), testnet "Wallet 1", Nym mixnet on. Every transaction below was sent through Nym from the wallet's normal Send screen.

Until now the "name moved" protection was covered only by unit tests (`recheckZnsContacts.test.ts`). To see it for real we registered a testnet name of our own and moved it. Both addresses used are the wallet's own (address 1 and a new address 2). They are masked here, as are the one-time code and the full treasury address.

## What happened, in order

| Block | Tx | What |
|---|---|---|
| 4,761,350 | `81f640bc28a7ba318f64f66493baf5bd895a58d1af23e0cf350fb9df368e165c` | **Claim.** 0.03 TAZ to the ZNS testnet treasury (`utest1tquw9k9q…`, as the resolver's `status` reports it), memo `ZNS:claim:1y:privatenamestest:<address 1>`. The price is $18 a year for a name of 10 or more characters; 0.03 TAZ covered it at the mint's rate. |
| 4,761,352 | `2626b3c5…94ee2f` | Mint's reply memo: "Thanks for claiming privatenamestest.zec! Your name is registered until …" |
| | | 05:28 UTC: our directory, downloading over Nym, resolves `privatenamestest` to address 1. |
| | | Saved as a contact from the name: label "Private Names Test", `znsAlias` `privatenamestest.zec`, address 1. |
| 4,761,361 | `01f514b1ebf0f86e134e4570bd88985377efe0908f1e9a71e203dbea5f8a2bb9` | **Move requested.** 0.002 TAZ, memo `ZNS:update:none:privatenamestest:<address 2>`. |
| 4,761,362 | `d24c49ea…18ead4dd` | Mint's one-time code, sent by memo to address 1 (the name's current owner): `ZNS:otp:<code>:privatenamestest:update:<address 2>`. Arrived about one minute after the request. |
| 4,761,367 | `f3b7f986681ab0274786b92c1b6df88344cc6a3d635befc7ca3475846eb1bdbf` | **Code sent back** unchanged with 0.001 TAZ. |
| 4,761,368 | `9081b967…f4fa4b0a1` | Mint's reply: "Thanks for updating your address; privatenamestest.zec now points to …" |
| | | 05:34 UTC: the directory resolves `privatenamestest` to **address 2**. The testnet list now has 12 names. |

## The check before paying

05:36 UTC. In Send, the recipient was address 1, the contact's saved address: Send labelled it "Contact · Private Names Test". 0.001 TAZ, then **Review & send**.

The pre-payment check downloaded a fresh list over Nym (`[zns] test: ready 12 names 3744 bytes`) and found the name now points elsewhere. The confirm dialog read:

> **privatenamestest.zec points to a new address**
> Saved in contacts: `utest1lh30…` (address 1)
> Resolves to now: `utest14gjf…` (address 2)
> Your payment goes to the new address, and the contact will follow it. Check this change with Private Names Test before confirming.
> Route: Nym mixnet · [Cancel] [Send to the new address]

We pressed Cancel. Nothing was paid.

So a stale list or stale contact does not silently pay an old address: the wallet checks a list under 60 seconds old and makes the change visible before signing. The lookup itself asked the server nothing about the name: it was the same fixed request as every other download.

## Notes

- Stock Zingo hides contacts whose address belongs to the wallet itself (`Addressbook.tsx`), so "Private Names Test" doesn't appear in the Address Book list. It is still a contact, and the Send screen and the pre-payment check use it. With a name owned by someone else the contact would be listed as usual. We could only move a name between addresses we control.
- Total cost: 0.033 TAZ plus four network fees of 0.00002.
- The name `privatenamestest` stays registered on testnet, pointing at address 2, until it expires.
