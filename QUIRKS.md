# Quirks

The port follows the 2014 original exactly, checked by `tools/parity.mjs`. These look odd but are the original's. Do not "fix" them without the author's word.

- There is no objective and no way to win.
- Crimson and copper berries sell for $0 at a new shop: the half-price rate rounds down per berry. The author chose to keep this (December 30, 2026).
- Crimson berries prevent a starvation point but heal nothing. Copper heals 1, up to silver, 7.
- Meals come due every 8 hours, but the eating screen only opens on the island map. After a long stay in town, several can come in a row.
- Health 0 is alive with five empty hearts. Death is below 0.
- Stepping into a bush restarts its 24-hour wait, even if it had no berry.
- The tent adds hunger (a third of the time awake, and 8 hours more when it removes a point of sleep deprivation).
- A shop visit is one purchase or sale, then you are back outside.
- The welcome sign covers part of the first screen until the first key.

## Changed

- **Quests.** The original marks the "?" houses "quest" but nothing happens in them. Here they ask for berries, or for a parcel to be taken to a house in another town. Finishing pays money and offers one night's sleep, which works like the tent. A request waits until it is filled; the next comes 3 game days later. One parcel at a time. Still no way to win. Berries are paid at full list price: about twice what a new shop gives, and less than it charges. Parcels pay $3 for each screen between the towns.
- **Save.** The island is saved in the browser after every key and restored on return. Dying or Restart ends it. The original has no save.
- **Held keys.** A held arrow steps at once, then walks 10 steps a second after a quarter of a second, on any browser (the original used the keyboard's own repeat). Holding stops at a bump, a boxed berry or a new screen, and starts again with a new press, so it cannot walk through a meal.
- **Gamepad.** D-pad or left stick moves. Once dead, A or Start begins a new island; neither does anything while alive.

## Fixed

- In a jade town's shop, picking a berry to buy or sell should draw a silver box. The original's table names an image that does not exist (`box`, not `silverbox`), so drawing stops with an error partway through the screen. The port draws the box.
