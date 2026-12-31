# What to do about the QA findings

Decided by the user on December 30, 2026, one finding at a time. Numbers match `QA.md`. All of it was built the same day. The amounts marked (tune) were checked with `tools/sim` and kept.

## Balance

1. **Sleep:** beds for sale in towns, about $10 a night (tune). The one tent stays, and stays free.
2. **Late game:** meals grow each week: one berry in week 1, two in week 2, and so on (tune the pace).
3. **Money:** no separate change. Beds and growing meals should use it up; measure again.
4. **Rare berries:** rarer berries fill more: crimson 1, copper 2, gold 3, jade 4, turquoise 5, azure 6, amethyst 7, silver 8. In week 1 any berry is a full meal.
5. **Batch prices:** price each berry in turn, buying and selling, so a batch totals what single visits would.
6. **Rare berry quests:** turquoise or rarer asks for one berry and pays a bit more than a new shop charges (a silver costs $68, so about $80).
7. **Parcels:** pay for the quickest walk, about $8 an hour (tune), and show the walking time before the player accepts.
8. **Quests and survival:** no separate change. The free night after a quest stays; measure again.
9. **First day:** four starts to pick from: food and money, just money, just food, nothing. Three crimson berries and $8 (tune).

## What a player can see

10. **Shop prices:** a price board in the shop's first room, with the buying and selling price of the next berry of each kind, least filling first. No total in the "How many?" room unless the user asks.
11. **Carrying:** the side panel lists each kind carried, with its count, below the money.
12. **Clocks:** labels SLEEP and MEAL, counting down to when each is due, and a short reason when health is lost.
13. **Bushes:** leave as they are.
14. **Berries told apart by colour:** leave as they are.
15. **Town names:** show for about three seconds, whatever keys are pressed.
16. **Map:** none. Remembering the island is the game.
17. **Death:** show the cause, the days survived and the best so far, kept separately for each start.

## Handling

18. **Shops:** same walk-around rooms with the doors near the berries, and a deal returns you to the shop's first room. Aim for half the key presses or fewer.
19. **Boxing:** a boxed berry stays boxed. NONE cancels. BUY and SELL open only once something is boxed.
20. **Restart:** opens the start picker with "Keep playing" first. The island is replaced only when a start is chosen.
21. **Touch:** four arrow buttons under the picture, on touch screens only.

## How it came out

Simulated lives of up to 60 days, after the changes (`tools/sim`, December 30, 2026). The samples are small, so treat these as directions.

- **Casual players** (51 lives, all four starts together): typically last 31 to 36 days. Before, 24 of 61 were dead by day 20; now about 27%.
- **Perfect memory** (7 lives, starting with nothing): none died in the first 20 days, and most were alive at day 60, the limit of the run.
- **Money** has a use: casual players held about $200 in weeks two and three, and it was mostly gone by day 30.
- **Bed prices** of $6 and $10, and meals growing every 7 or 10 days, made no difference large enough to see in runs of about 20 lives. $10 and 7 days were kept.
- **A sale** takes about 26 key presses, from the street and back, instead of 51.
- A few players still die in the first week or so without a dollar or a finished quest.
