# QA pass, December 30, 2026

Played by Claude Code: by hand, and with simulated players (`tools/sim`) on the real rules. No rule was changed.

The simulated "casual" player explores, picks what it sees, shops and does quests, but forgets a screen 12 hours after leaving it. The "perfect memory" players never forget. People are somewhere between, so read the numbers as directions, not predictions.

## Balance

1. **Sleep decides everything.** Of the health missing when casual players died, 83% was sleep and 17% food (24 deaths in 61 lives of up to 20 days). There is one tent on 124 screens of land. About half had not found it after 3 days, and 14 of 61 never did; 12 of those 14 died. With no sleep at all, death comes at exactly day 11 however well you eat.
2. **Once you know where the tent is, nothing can hurt you.** 63 of 63 perfect-memory lives reached day 20, nearly always at full health from day 2 or 3. One visit to the tent a day and three berries is the whole game. There is little between "doomed" and "safe".
3. **Money has no purpose after the first days.** A crimson berry costs $2 and fills you as well as any other. Casual players earned about $22 a day from quests and spent $10 on food; survivors ended with hundreds. Before quests, money hardly existed: typical shoppers traded only a handful of berries in 20 days.
4. **Rare berries are not worth finding.** All berries fill you the same; rarity only heals starvation, which is seldom the problem. A silver berry, 1 bush roll in 511, sells for $8.
5. **Selling one at a time pays better.** Six amethysts fetch $12 together, $24 in six visits. A bigger batch can even fetch less than a small one. At about 60 key presses a visit, the game pays you to be bored.
6. **About a third of berry quests are out of reach.** 31% ask for turquoise or rarer. All 20 bushes together give about one turquoise every 3 days, one azure a week, one silver a month. Buying them costs more than the quest pays. Such a quest then sits there for good. Casual players finished 24 parcels to 6 berry quests.
7. **Parcel pay ignores the road.** Pay follows the straight line, the walk does not: half take 90 minutes or less, one in ten over 5 hours, the worst 12 hours. Pay runs from about $3 to $12 an hour, and the arrows do not warn you.
8. **Quests hardly save anyone.** On the same 61 islands, 24 casual players died with quests and 26 without. The bed is offered when a quest happens to end, not when you need it.
9. **A slow first day is luck.** A third of casual players had no berry of their own by the first meal, 8 hours in. With $0 there is nothing to do about it but walk. (Parcels do give a way in.)

## Things a player cannot see

10. **Shops never show a price.** Not what a berry costs, what yours sells for, or the total. Crimson and copper "sell" for $0 without a word.
11. **You cannot see what you carry**, except at a meal or in a berry quest.
12. **Nothing explains the two clocks**, the 8-hour meal, the 24-hour sleep, or what the tent is for. A lost half heart does not say why.
13. **Bushes and berries are hard to spot.** An empty bush is dark green on near-black, and crimson berries, the commonest, almost disappear on it.
14. **Berries are told apart by colour alone**: the same three dots in eight colours, never named in shops or at meals. Hard for a colour-blind player.
15. **A town's name shows for one key press.** Holding a key, that is a tenth of a second.
16. **There is no map**, though the game is about finding your way back to one tent.
17. **Death says only "DEAD!"**: no cause, no days survived, nothing to beat.

## Handling

18. **Shops take too many keys.** Selling one berry took 51 presses, and each visit allows one purchase or sale. Rooms and shops are 22% of all key presses.
19. **Walking past a boxed berry unboxes it.** It happened by accident in the hand-played game: I walked out through "Buy" having bought nothing, with no message.
20. **Restart does not ask.** One click ends an island that may be hours old.
21. **No touch controls.**

## What held up

- 2.4 million random key presses, quest rooms included: no crash, no negative money or berries, and 24,760 save and reload checks all exact.
- No way was found to make money by buying and selling in one shop.
- No simulated player got stuck. Every town has at least one quest house.
- Not tested: a real gamepad, lives past 20 days, and real people, who will find things a simulation cannot.
