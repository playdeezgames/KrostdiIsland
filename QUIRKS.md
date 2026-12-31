# Quirks

The port began as an exact copy of the 2014 original (the tag `faithful-2014`). On December 30, 2026 the author played it again and agreed the changes in `DECISIONS.md`. The island, walking, towns and bushes are still the original's, checked by `tools/parity.mjs`. These look odd but are deliberate. Do not "fix" them without the author's word.

- There is no objective and no way to win.
- Crimson and copper berries sell for $0 at a new shop: the half-price rate rounds down per berry. The author chose to keep this (December 30, 2026).
- Crimson berries prevent a starvation point but heal nothing. Copper heals 1, up to silver, 7.
- Meals come due every 8 hours, but the eating screen only opens on the island map. After a long stay in town, several can come in a row.
- Health 0 is alive with five empty hearts. Death is below 0.
- Stepping into a bush restarts its 24-hour wait, even if it had no berry.
- The tent adds hunger (a third of the time awake, and 8 hours more when it removes a point of sleep deprivation).
- Bushes and berries are hard to see, berries are told apart by colour alone, and there is no map. The author was asked about each and chose to keep it.
- Shop prices never recover: each purchase raises them for good and each sale lowers them for good. With growing meals this is what ends a long life.
- The welcome sign covers part of the first screen until the first key.

## Changed

- **Meals grow.** One unit of food in the first week, two in the second, and so on. Crimson fills 1, copper 2, up to silver 8, and what is over a meal's size is wasted. A meal left half eaten puts off the next by as much as was eaten; only eating nothing costs health.
- **Beds.** Every shop sells a night's sleep for $10. It works like the tent, which is still free.
- **Shops.** A price board shows what the next berry of each kind costs and fetches. Each berry is priced in turn, so a batch costs what single trades would. The doors are near the goods, a deal leads back to the first room, a boxed berry stays boxed, and Buy or Sell opens only once something is boxed.
- **Four starts.** Three crimson berries and $8, just the money, just the berries, or nothing (as in 2014). Restart opens the room where one is picked; the island is replaced only then.
- **Panel.** The clocks are labelled and count down to when sleep and a meal are due. Below the money are the berries carried, and a parcel's way at the bottom.
- **Messages.** Losing health says why, and a town's name shows for three seconds. Death shows the cause, the days survived and the best for that start.
- **Touch.** Four arrow buttons, on touch screens only.
- **Quests.** The original marks the "?" houses "quest" but nothing happens in them. Here they ask for berries, or for a parcel to be taken to a house in another town. Finishing pays money and offers one night's sleep, which works like the tent. A request waits until it is filled; the next comes 3 game days later. One parcel at a time. Still no way to win. The four commoner berries are paid at full list price: more than a new shop gives, and less than it charges. The four rarer are asked for one at a time and pay a little more than a new shop charges. Parcels pay $8 for each hour of the quickest walk, which is shown before you accept.
- **Save.** The island is saved in the browser after every key and restored on return. Dying or Restart ends it. The original has no save.
- **Held keys.** A held arrow steps at once, then walks 10 steps a second after a quarter of a second, on any browser (the original used the keyboard's own repeat). Holding stops at a bump, a boxed berry or a new screen, and starts again with a new press, so it cannot walk through a meal.
- **Gamepad.** D-pad or left stick moves. Once dead, A or Start opens the picker and then takes the line you stand at; neither does anything while alive.

## Fixed

- In a jade town's shop, picking a berry to buy or sell should draw a silver box. The original's table names an image that does not exist (`box`, not `silverbox`), so drawing stops with an error partway through the screen. The port draws the box.
