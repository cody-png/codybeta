# Kuray Infinite Fusion - Feature Guide

KIF brings the features of Kuray's Infinite Fusion 0.20.7 to Pokémon Infinite Fusion 6.9 (KIF 1.x was built on PIF 6.8.2). Everything is optional and lives in **Pause menu > Options** (also on the load screen): one screen, which also holds PIF's own options (volume, text speed, screen size, difficulty, speed-up, sprites, challenge rules), with sections on the left (Shinies, Battles, Pokémon, Graphics, Self-Battle, Challenges, Game, System, **Modules**, **Mods**, **Presets**) and that section's settings on the right, under headings. Up/Down picks, Right opens a section, Left/Right changes a setting (its choices show as a bar), Esc goes back. An orange dot marks a setting you changed; **Z** sets it back to its default (the bottom bar shows the default and whether the setting is per save or for all saves). **D** (or Q) opens the search bar (the screen shows whichever key you've bound): type, and the list shows the matching settings of every section as you type (every word has to be in the name or the description); Enter goes to the results, Esc closes the bar. The box at the bottom explains the selected setting (a long text moves up by itself). Sub-settings, such as the Base Stats sliders, only show while their setting is on. A section whose settings all belong to modules that are Off is greyed out and skipped; each module in **Modules** says which sections hold its settings. Buttons other mods add to Options are listed under **Mods**.

### Modules

Every feature belongs to a module. Each module can be:

- **Off** *(default for every module)* - the game plays like PIF: the module's features, settings, pause menu and PC entries are gone.
- **On** - the features work and their settings are listed in the Options sections.
- **Hidden** - the features work, but their settings aren't listed (for a tidier menu once you've set things up).

| Module | What's in it (sections below) |
|---|---|
| Auto Battle | Auto-Battle and its options, Self-Battle from the PC |
| Shinies | Shinies: custom colours, odds, gamble, selling, Poké Radar chains |
| Graphical Changes | EBDX battles, battle box extras, Move Effectiveness, battle camera, big icons, game font, dark mode, living title screen |
| Information | The Glossary, fusion preview and fusion screen, the improved Pokédex (evolutions, sprites), IVs and EVs in the summary |
| Battles & Challenges | Battle format, damage variance, Battle AI, Challenges, battle mechanics, level caps, EXP/EV/IV modes, Rocket mode, catching extras, Gym Leader teams, trainers keeping their rolled teams |
| Randomizer | The randomizer (incl. Entrances) and gym leader teams. Off plays a randomized save without the randomizer until it's turned back on |
| Pokémon & Fusion | Fusion rules and base stats, the fusion builder (pick the fusion's head and body, types and moves when fusing, and change the types later from the Summary), breeding, evolution lock, item effects, gender, move learning, Tutor.net, type overrides |
| Kuray Shop | The Kuray Shop and the Held Items shop in the pause menu, the held items sold there, Streamer's Dream |
| K-Eggs | K-Eggs (sold in the Kuray Shop) |
| PC & Saves | PC extras (Kuray Actions), quicksave, eggs hatching into the PC |
| Import & Export | Exporting Pokémon to files and importing them back |
| Quality of Life | Pause menu extras, quick field moves, speed-up, intro skip, title screen links, Wonder Trade names, shenanigans |
| Mod Settings | The **Mods** section of Options: every installed mod with On/Off, and its settings |

Battle Info and Save Backups are in no module: they are always available.

Things a module changes while the game starts (some data tables) stay in place until the next start. Pokémon & Fusion's base stat rules apply the next time a Pokémon's stats are worked out (level up, evolving...).

Settings of always-available features (frame rate, updates, caches) are in the **System** section, with **Increment Slider by** and **DEBUG**. Switch modules in the **Modules** section.

The first time the game starts, it asks **How do you want to play?** - **Classic KIF** (every module On), **PIF only** (every module Off, plays like Pokémon Infinite Fusion) or **Let me choose** (opens Modules). Classic KIF leaves the features KIF 0.20.7 never had (EBDX battles, Move Effectiveness, Fusion Screen, Battle Info, Battle Camera) Off; turn them on in KIF Settings. You can change everything later in Options > Modules.

Players who were already playing KIF before Modules existed get every module turned On once, so nothing they had set up stops working.

The box at the bottom says whether a setting is for **all saves** (shared by every save file) or **this save** (belongs to the save you're playing). Per-save settings only appear once a save is loaded, so the title screen's Options shows fewer.

The sections below list every setting by its original KIF menu; the table above says which module each belongs to.

Defaults are shown in *(italics)*.

---

## Shinies

### Global

- **Shiny Animation** - On / Off / All *(On)*. Plays the sparkle when a shiny enters battle. All plays it for every Pokémon, shiny or not.
- **Shiny Icons** - Off / On *(Off)*. Gives party and PC icons the same KIF shiny colours as the battle sprite. Looks nicer but costs performance.
- **Shiny Cache** - Permanent / Per Session / Off *(Permanent)*. KIF shiny sprites are generated once and remembered. Per Session forgets them when you close the game; Off regenerates them every time (slowest).
- **Shiny Filter** - Off / Filtered / Hybrid *(Hybrid)*. KIF's colour shifts can wash out a sprite's outlines and shading. Filtered keeps every shiny readable, Off shows the raw KIF colours, and Hybrid filters half of all shinies and leaves the other half raw.

### Per-save

- **Shiny Colors** - Simple / Normal / Advanced *(Normal)*. How KIF shinies are coloured. Simple only shifts the hue (fastest). Normal also shifts colour channels. Advanced is the full system with the widest variety (slowest).
- **PIF's Improved Shinies** - Hybrid / Split / Vanilla / Off *(Hybrid)*. How KIF's shiny colours combine with PIF's own shiny palettes.
  - Hybrid: every shiny gets KIF colours, and most also get PIF's palette.
  - Split: some shinies get PIF colours, some KIF colours, some both.
  - Vanilla: PIF shinies only.
  - Off: KIF shinies only.
- **Shiny Fuse Dye** - Off / On / Random *(Off)*. On: fusing a shiny keeps its colours on the result, so you can "dye" a fusion. Random: the colours are re-rolled after every fusion or unfusion.
- **Shiny Gamble Odds** - slider, 0-1000 *(100)*. The odds for the PC's Shiny Gamble: 1 in this number. 0 means every gamble wins.
- **Wild Shiny Odds** - slider, 1-65536 *(16)*. Your shiny chance out of 65,536. 16 is the standard 1 in 4,096; raise it for more shinies. Use "Increment Slider by" (see the end of this guide) to move it faster.
- **Shiny Trainer Pokémon** - Off / Ace / All / Normal *(Normal)*. Off: opposing trainers' Pokémon are never shiny. Normal: they can be shiny at your Wild Odds. Ace: as Normal, and each trainer's strongest Pokémon is shiny. All: every one is shiny.
  - Off: trainers' Pokémon have normal shiny odds.
  - Ace: every trainer's ace is shiny.
  - All: every trainer Pokémon is shiny.
  - Normal: trainer Pokémon use the same shiny odds as your Wild Shiny Odds slider. (This used to be called Disabled.)

---

## Battles

All options in this menu are per-save.

### Battle format and control

- **Battle Format** - 1v1 / 2v2 / 3v3 *(1v1)*. Turns battles into doubles or triples whenever the game allows it.
- **Format Applies To** - Wild / Trainers / Both *(Wild)*. Which battles Battle Format affects.
- **Auto-Battle** - Off / On *(Off)*. The Auto-Battler: an ally AI picks your moves and replacements for you. Your Pokémon still count as yours the rest of the time (badge boosts, Pickup, Pay Day).
- **Auto-Battle Shiny Stop** - Off / On *(Off)*. Turns Auto-Battle off as soon as a shiny wild Pokémon appears.
- **Auto-Battle Switching** - Ask / AI decides / Stay in *(AI decides)*. When a trainer is about to send in a Pokémon: with AI decides, the battle AI (PIF's or DemICE's, whichever is set) looks at the new Pokémon and decides whether yours switches out, and into whom.
- **Auto-Battle Level Up** - Show stats / Continue *(Continue)*. Whether the level-up stat windows wait for you.
- **Auto-Battle New Moves** - Ask / AI picks / Skip *(AI picks)*. When a Pokémon with four moves wants a new one: the battle AI keeps the four it rates best against the opposing team (the new move may not make the cut), or new moves are skipped. Picks are noted in KIF_log.txt with verbose logging.
- **Auto-Battle Evolutions** - Watch / Automatic *(Automatic)*. Evolutions right after a battle play by themselves (B still stops one); a move the new form wants follows Auto-Battle New Moves.
- **Damage Variance** - Off / On *(On)*. Off removes the random damage roll, so a move always does the same damage.
- **Battle AI** - PIF / DemICE *(DemICE)*. Which brain opponents use. DemICE's AI (from the community hard-mode mods) plays smarter and focuses on its best move. PIF is PIF's own AI.
  Both AIs know the Frostbite and Drowsy options (a frostbitten or drowsy Pokémon is not treated as frozen or asleep), and use Mean Look, Block or Spider Web when trapping pays off: with Perish Song, on a foe that loses HP every turn (Toxic, Leech Seed, Curse, Nightmare), or on a foe that can barely hurt them.

### Battle mechanics (by Bluewuppo)

- **Modern Hail** - Off / Hail / Snow *(Off)*. Hail: Ice types get a defence boost during hail. Snow: hail becomes Gen 9 Snow.
- **Weather Setter Immunity** - Off / On *(Off)*. A Pokémon with Sand Stream takes no sandstorm damage and one with Snow Warning no hail damage, whatever its types (for example a Crobat/Tyranitar fusion that is Poison/Dark). It works like Sand Veil: any sandstorm, not only its own. Foes get it too.
- **Frostbite** - Off / On *(Off)*. Replaces Freeze with Gen 9-style Frostbite: the Pokémon can still act, but takes damage each turn.
- **Drowsy** - Off / On *(Off)*. Replaces Sleep with Drowsy: the Pokémon isn't fully disabled.
- **Pre-Status** - Off / On *(Off)*. Adds *Start Battles* to Kuray Actions (PC or party menu): Normal / Burned / Poisoned. A Pokémon set to Burned or Poisoned gets that status each time it is sent out without one, for Guts, Poison Heal, Quick Feet or Marvel Scale without a Flame Orb or Toxic Orb. It only happens if it could be burned or poisoned (not a Fire type for burns, not a Poison or Steel type for poison, not with Water Veil or Immunity...). Burned unlocks for the save once you have a Flame Orb (in the Bag, or held by a Pokémon in your party or PC), Poisoned once you have a Toxic Orb; until then the choice shows "(needs Flame Orb)", and picking it offers to unlock it for that one Pokémon for $10,000. A paid unlock stays with the Pokémon: a fusion gets both parts' unlocks, and after unfusing each part keeps its own plus the fusion's. A Pokémon already set to one keeps it. The Kuray Shop sells the Flame Orb and Toxic Orb for $100,000 each.
- **Bug Type Buffs** - Off / Defensive / + Offensive *(Off)*. Defensive: Bug resists Fairy, Psychic and Dark. + Offensive: also makes Fairy weak to Bug moves.
- **Ice Type Buffs** - Off / On *(Off)*. Ice resists Water and Flying.
- **Show Lv. in BSM** - Off / On *(Off)*. In PIF's Base Stats Mode, still shows Pokémon levels in battle. The level doesn't reflect their stats there.
- **Level Up Stats** - Show / Skip *(Show)*. Skip leaves out the two stat windows after a level up (the gains, then the new stats) in every battle, PIF's or EBDX's. The level up message still shows. Auto-Battle Level Up still works as before.

---

## Pokémon

All options in this menu are per-save.

### Levels and experience

- **Level Cap** - Off / Easy / Normal / Hard *(Off)*. A forced level cap that follows your badges, from generous (Easy) to strict (Hard).
- **Cap Behavior** - Smart / Lock / RC *(Smart)*. What happens at the cap.
  - Smart: experience is banked and given back when the cap rises.
  - Lock: no experience past the cap.
  - RC: you get Rare Candies instead (sent to your PC when the Bag is full).
  - A Rare Candy used while the cap is on takes the Pokémon straight to the cap, and it learns the moves of the levels it skipped.
- **ExpAll Redistribution** - slider, 0-10 *(0)*. While Exp All is active, moves 10% per step of its experience toward your lower-level Pokémon.
- **No-EVs Mode** - Off / On *(Off)*. Pokémon have no EVs at all.
- **Max IVs Mode** - Off / On *(Off)*. Every Pokémon has perfect IVs.
- **EVs Train Mode** - Off / On *(Off)*. Defeated Pokémon give no EVs. Only Power items give EVs, so you can train exactly what you want.
- **EV Allocation** - Off / On *(Off)*. EVs won in battle don't go on stats by themselves: they wait on the Pokémon as EV points, and you spend them on the Summary's Skills page. Press USE there, Up/Down picks a stat, Left/Right takes or gives 4 EVs, ACTION puts every EV back into points (free to redo), USE when done. The usual limits stay (252 in one stat, 510 in all). Vitamins and feathers still raise their stat directly. Points left over after turning it Off can still be spent.
- **Trainer Exp. Boost** - slider, 0-1000% *(+50%)*. Extra experience from trainer battles.

### Catching

- **Rocket Mode** - Off / On / All Balls *(Off)*. Lets Rocket Balls (sold in the Kuray Shop) steal trainers' Pokémon. All Balls lets any ball do it. Stolen Pokémon follow the Level Cap like your own (one stolen above it is held at the cap; its extra Exp is saved for later).
- **Recover Consumables** - Off / On *(Off)*. Berries, gems and other items your Pokémon use up in battle come back afterwards.
- **Skip Caught Prompt** - Off / On *(Off)*. With a full party, a caught Pokémon goes straight to the PC with no question asked.
- **Items to Bag** - Off / On *(Off)*. A Pokémon that already holds an item can still steal with Thief or Covet in wild battles, and still finds items with Pickup after a battle. The new item goes to the Bag and it keeps its own. Trainer battles stay as before (their items come back after the battle), and only the wild Pokémon's own item can be taken (not one you gave it with Trick).
- **Critical Captures** - Off / On *(On)*. Critical captures can happen with any ball, and get more likely the more Pokémon you own. Off keeps only PIF's own last-ball critical capture.

### Fusion

- **Self-Fusion Stat Boost** - Off / On *(Off)*. A Pokémon fused with itself gets a stat boost scaled to its base stat total.
- **Fusion BaseStats** - Off / Head / Better *(Off)*. Choose how your fusions' base stats are made. The six sliders under it set, per stat, what percentage comes from the head (Head) or from whichever parent has the higher stat (Better).
- **NPC Fusion BaseStats** - Off / Head / Better *(Off)*. The same, for other trainers' and wild fusions. Has its own six sliders.
- **Dominant Fusion Types** - Off / On *(Off)*. Brings back the pre-v6 fusion typing, where dominant types such as Steel or Water take priority. With randomized types it uses the types a species has in your game (a Bulbasaur randomized to Ice makes Ice fusions).
- **Head Legendary Breeding** - Off / On *(Off)*. Fusions with a legendary head can breed again, as in older PIF versions.

### K-Eggs

K-Eggs are sold in the Kuray Shop (see "Game > Kuray QoL").

- **K-Eggs Fusion Pool** - Off / On *(Off)*. When an egg rolls a fusion, the second Pokémon comes from the same egg's pool. Off makes it random.
- **K-Eggs 1st Form Only** - Off / On *(Off)*. On: K-Eggs only give the first stage of an evolution line (Pichu, not Pikachu), both halves of a fused egg included. A tier egg with no first stages in its range uses its full list.
- **K-Eggs Rarity** - On / Off *(On)*. On: rarer Pokémon (lower catch rate) come out less often. Off: every Pokémon in the pool has equal odds.
- **K-Eggs Fusion Odds** - slider, 0-100% *(20%)*. The chance that a K-Egg gives a fusion.
- **K-Eggs Usage** - Pokémon / Egg *(Pokémon)*. Using a K-Egg gives a level 1 Pokémon, or an Egg that hatches into it.
- **K-Eggs Rewards** - slider, 0-10 *(3)*. How many of each new K-Egg tier you get for free when it unlocks.

### Other

- **Unfuse Traded** - Off / On *(Off)*. Allows unfusing Pokémon you got through trades.
- **Event Moves** - Off / On *(Off)*. The Egg Move Tutor (and the party's "Change moves") also offers event-exclusive moves.
- **Egg Moves** - Off / On *(Off)*. The party's "Change moves" also offers the Pokémon's egg moves (the Egg Move Tutor always does).
- **Improved Pokédex** - Off / On *(Off)*. Catching or evolving a fusion also registers its head and body Pokémon in the Pokédex.

---

## Graphics

### Global

- **Type Icons** (Type Display) - Off / PIF / Ico / TCG / Sqr / FGM / Txt *(PIF)*. Shows each foe's in-battle types on its HP box. PIF = PIF's own icons; this takes the place of PIF's Type Icons (Enemy) setting.
- **Type Icons (Player)** - Off / On *(On in a new game; Off on saves from before 6.9)*. PIF 6.9's setting for your own Pokémon: the same icons next to your Pokémon's HP box, in the Type Display style (PIF's small icons with Off, PIF and Txt). Global.
  - Ico: icons by Lolpy1.
  - TCG: trading-card style.
  - Sqr: square icons (Triple Fusion by Lolpy1).
  - FGM: icons by FairyGodmother.
  - Txt: plain text.
- **Swap BattleGUI** - Off / Type 1 / Type 2 *(Off)*. Alternative HP/Exp bar designs by Mirasein.
- **Battle Camera** - PIF / Wide / Wider *(Wide; PIF with Classic KIF; global)*. In PIF's battle screen (not EBDX), double and triple battles are zoomed out so every Pokémon is fully visible. Wide: in doubles your Pokémon are a bit smaller (PIF draws them very large) and both pairs are spaced out. Wider: in doubles your Pokémon are smaller still, the same size as the foes. In triples both Wide and Wider draw every Pokémon at the foes' size, spaced out. Single battles look as in PIF. Part of Graphical Changes.
- **EBDX Battles** - Off / On *(Off)*. Elite Battle DX battle visuals (Luka S.J.; the version from KIF Multiplayer by Aleks): animated backdrops, camera, move animations and its own battle boxes and menus. Also **EBDX Camera Zoom**, **EBDX Stat Stage Icons** and **EBDX Own Trainer Animation**. Type Display works on EBDX's boxes too. KIF's coloured shiny star shows on its boxes too (the name stays gold). Turning the Graphical Changes module Off gives PIF's normal battles.
- **Fusion Preview** - Off / On *(Off)*. When fusing, shows the real sprite of fusions you haven't seen yet instead of a silhouette, with shiny colours if the result will be shiny.
- **Big Pokémon Icons** - Off / Limited / All *(Off)*. Icons use a small version of the Pokémon's battle sprite.
  - Limited: party, summary and other screens.
  - All: also the PC boxes.
  - The party screen adjusts its layout for them: the level sits by the HP, and status badges (PSN, FNT...) sit on the sprite.
- **Game's Font** - Default / FR/LG / D/P / R/B *(Default)*. Changes the game's font.
- **Map Zoom** - Normal / Far *(Normal)*. Far zooms the overworld out (map pixels at 1x instead of PIF's 2x), so you see about four times as much of the map. Menus, message boxes, the map name sign and battles keep their size. Zoomed out, the camera stops at a map's edge when no other map joins there, and a room smaller than the screen sits in the middle. In dark caves the lit circle shows the same tiles as at Normal. If a mod with its own map zoom has its zoom on, Map Zoom waits (works as Normal) until that zoom is Off.
- **Evolution Sprites** - Hidden / Shown *(Hidden; Options > Graphics > Pokédex, Information module)*. Swapped sprites are always listed; Hidden leaves out the evolution lines. In a fused Pokémon's Summary > Pokédex > Sprites, the list also has the sprites of the other head and body combinations of its two evolution lines: Swapped (head and body the other way round, so Blastoise/Charizard can wear a Charizard/Blastoise sprite) and Evolution line (every head and body pair of the two lines, both ways). A label over the sprite names its group (This fusion, Swapped, Evolution line). The pick is for that one Pokémon and only changes its look, not its species, types or stats; after unfusing, a pick that no longer fits is dropped. An unfused Pokémon lists only its own sprites. With Random Sprites Off the pick still shows for that Pokémon only (every other Pokémon keeps the one sprite per species; picking one of its own species' sprites sets that species' sprite as before); evolving picks a new sprite as before. Choosing which sprites can appear at random (Down on that page) still lists only its own species (Random Sprites On only).

### Per-save

- **Dark Mode** - Off / On *(Off)*. Dark Pokédex, Summary and PokéNav screens, plus dark battle menus.

---

## Self-Battle

All options in this menu are per-save, and it also holds the Import and Export options. They control the PC's **Battle** and **Import/Export** features (see "Elsewhere in the game" at the end).

### Import & Export

- **Import Level** - Default / 1 / 5 / 50 / 100 *(Default)*. Sets the level of imported Pokémon, or keeps their original level.
- **Import De-Evolve** - Off / On *(Off)*. Imported Pokémon become their baby form.
- **Import as Egg** - Off / On *(Off)*. Imported Pokémon arrive as Eggs.
- **Import Without Deletion** - Off / On *(Off)*. Keeps the file in the import folder after importing, so it can be imported again. Off: the file is renamed to `.json.imported` (nothing is deleted; remove those yourself).
- **Delete on Export** - Off / On *(Off)*. Removes the Pokémon from your game when you export it.
- **Export Sprite on Export** - On / Off / Shiny *(On)*.
  - On: saves the Pokémon's picture (.png) next to its file.
  - Off: saves the file only.
  - Shiny: saves a shiny-coloured picture, but exports the Pokémon itself as non-shiny.
- **Import Sprite on Import** - On / Read-Only / Off *(On)*.
  - On: uses the picture that comes with an imported Pokémon.
  - Read-Only: reads the picture without copying it.
  - Off: ignores it.

### Self-Battle

- **Battle Size** - 1-6 *(6)*. How many Pokémon the opponent gets in a Self-Battle.
- **Player Size** - 1-6 *(6)*. How many Pokémon you get when your team is randomized.
- **Level** - Default / 1 / 5 / 10 / 50 / 70 / 100 *(Default)*. Sets every Pokémon in a Self-Battle to this level.
- **Randomize Team** - Off / On *(Off)*. Your team is also drawn at random from the chosen pool.
- **Randomize Share** - Off / On *(On)*. You and the opponent may draw the same Pokémon.
- **Players Folder** - Off / On *(Off)*. Your random team comes from a separate exported-Pokémon folder.
- **Team Select** - Off / On *(On)*. Lets you pick your team before the battle.
- **Limitless Select** - Off / On *(On)*. Lets you pick any number of Pokémon (6 vs 1 and so on).
- **Battle Loop** - Off / On *(Off)*. Box Self-Battles repeat with new random teams. Hold B as a battle ends to stop.
- **Stat Tracker** - Off / On *(Off)*. Shows a win/loss counter while Auto-Battle and Battle Loop are both on.

Self-Battles use copies: nothing gains Exp, no money changes hands, and your team is restored and healed afterwards.

---

## Challenges

All options in this menu are per-save.

- **Unobtainable Pokémon** - a list of Pokémon you can never get on this save, randomized or not (also on the Randomizer's Exclusions page). Listed Pokémon can't be caught (the ball is refused and kept), hatched, received as gifts or in-game trades, or evolved into (the evolution stops with a message and the item is kept; other branches still work). A fusion counts as listed if any part is. *Fill by base stat total* lists everything at 580+, 501+ or a number you pick; *Save lists* / *Load lists* write `KIF_exclusion_lists.txt` in the save folder (with the randomizer's three banned lists) so other saves can load it. Your starter is never refused.
- **Metronome Madness** - Off / Normal / Hard *(Off)*. Normal: every Pokémon can only use Metronome. Hard: only yours.
- **Letdown** - Off / 1% / 5% / 10% / 25% / 50% *(Off)*. The chance that a Pokémon uses Splash instead of its chosen move.
- **Letdown Player Only** - Off / On *(Off)*. Letdown only affects your Pokémon.
- **Berserker** - Off / Easy / Normal / Hard / Chaos *(Off)*. Opponents' stats keep rising during battle.
  - Easy: +1 every 3 turns.
  - Normal: +1 every 2 turns.
  - Hard: +1 every turn.
  - Chaos: +2 every turn, and maxed out after 3 turns.
- **Nuzlocke** - Off / On *(Off)*. Only the first wild Pokémon you meet in each place can be caught; a place is a map without its floors, so all of Mt. Moon is one place. A Pokémon that faints is dead: it can't be healed or revived, fused or unfused, and a fusion that faints takes both halves with it. Poké Balls are refused when the Pokémon can't be caught.
  - **Fainted Pokémon** - Graveyard / Released / Stay *(Graveyard)*. After the battle a dead Pokémon goes to the Graveyard box, is released, or stays where it is, fainted for good.
  - **Nuzlocke whiteout** - Keep playing / Lock save / Blackout *(Keep playing)*. When the whole party is dead: the run is over and Nuzlocke turns Off; the run is over and the save is locked for good (the load screen marks it "Nuzlocke over" with a grave, and choosing it only offers View Graveyard); or you black out as usual and a Pokémon from the PC joins you.
  - **Dupes clause** - Off / On *(On)*. A Pokémon whose evolution line you already have (both halves, for a fusion), whether in your party, boxes, Day Care or Graveyard, or released after it died, doesn't use up the place.
  - **Shiny clause** - Off / On *(On)*. A shiny can always be caught and doesn't use up the place.
  - **Gift Pokémon** - Free / Counts *(Free)*. Free: gifts, eggs and trades never use up a place. Counts: a gift, egg or trade uses up the place you got it in, if you haven't had that place's encounter yet (you still get the Pokémon). Your starter never uses up a place.
  - **Kuray Shop** - Counts / Free *(Counts)*. The Kuray Shop's Pokémon (K-Eggs) never use up a place. Counts: you can buy one K-Egg on this run; after that the shop refuses another before taking any money (other items still sell). Free: no limit.
  - **Safari Zone** - Per area / Whole zone *(Per area)*. In the Safari Zone, meeting a Pokémon or failing to catch it doesn't use up the place; only a catch does. Per area: one catch in each Safari Zone area. Whole zone: one catch in the whole Safari Zone. After that, Safari Balls are refused (Bait, Rock and Run still work). The Dupes and Shiny clauses apply as usual.
  - **Pinkan Island** is left as in PIF: no Nuzlocke rule applies there. Catch as many as you like, gifts are free, a Pokémon that faints there isn't dead, and whiting out takes you back to the start of the island as usual. The Pokémon that go to your PC at the end of the quest (and Diancie) are ordinary Pokémon of your run: they don't use up a place and aren't dead.
  - **Nuzlocke Graveyard** - a box of the Pokémon that died on this run. It's on the pause menu (grave icon) while Nuzlocke is On with Fainted Pokémon: Graveyard, and on the PC once one has died. You can look at each one's Summary and where it died, but nothing in it can be moved, withdrawn, fused or released, and it is never one of your PC boxes.
  - **Soul Link** - Off / On *(Off; experimental)*. Links this Nuzlocke run with a friend's (the Soul Link rules come from Aleks (sKarreku) and Pigeon (@anunsocialpigeon)). Needs Nuzlocke On on both games.
    - **Soul Link** on the pause menu: link over a Multiplayer connection (Link with <name>, both of you pick it) or by swapping link codes (`KIFLINK-...`). The first encounter in a place pairs with your partner's first encounter in the same place; a place you reach first waits for them.
    - If either of you has no catch there (it fled or fainted), the pair is lost and the other catch dies. When a Pokémon dies, its pair dies in the other game too, wherever it is (party, PC, Day Care, or inside a fusion: a fusion carries the links of both halves, so one death can take two pairs). When one run is over, the other ends too.
    - While connected, events cross as they happen; otherwise **Share update code** gives a `KIFSL-...` code to paste in Discord and **Paste partner's code** applies theirs. A save loaded from before a death gets that death again the next time you connect, if your partner's game already had it. Codes are signed with the link's key, so nobody else can make or change them.
    - Linking shows whether your Nuzlocke rules, game mode / randomizer and link mode match your partner's; if not, you are asked again before linking.
    - On the party screen each linked Pokémon shows its partner's Pokémon and a dot (green alive, yellow at half HP or less, red dead or no pair, grey waiting for your partner's catch), and the box at the bottom shows the link and the selected Pokémon's pair (level, HP and place, as of your partner's last party while connected). When a pair dies, a card shows both Pokémon greyed. The Soul Link screen also has **Pairs** (every place: your Pokémon, your partner's, alive / dead / waiting) and **Soul Link log** (both players' events with their times, newest first; events made while Debug mode was on are marked "D"). The load screen shows "Soul Link: <partner>" on Continue.
    - A gift (Gift Pokémon: Counts), a Safari Zone catch and your starter (when you link before your first Poké Ball) pair like a wild catch, in the place they came from (the starter as "Starter"); places used before you linked stay unlinked, and the pairing screen says how many. A death that came before your catch in a place kills that catch on arrival. In Fused link mode the fusion can't be unfused.
    - A linked Pokémon only leaves by dying: it can't be released, traded, put in the Transfer Box, or deleted by an export, and Import is off while linked. Both of you play the link mode that was set when you linked.
    - The link keeps working after your run is over: choose Keep playing and Soul Link stays on the pause menu, or choose Lock save and pick the save on the load screen for **Share Soul Link code**, so a partner who was offline hears of it too. **Unlink** tells your partner.
    - Catches and misses your partner makes show as a line on the map. In a Fight together battle nobody catches in, your place is used up too when the host is your partner. The partner's icon and dot show on the Summary's first page, the type rule warns on the party screen, and the partner's current nickname shows in the pair lists. Long update codes split into parts that fit one Discord message; paste them in order.
    - **Link mode** - Linked / Fused *(Linked)*. Fused: when a pair is made, your catch becomes a fusion with your partner's catch (yours is the head, theirs the body), and theirs the other way round.
    - **Soul Link type rule** - Off / On *(Off)*. Warns on the Soul Link screen when two linked Pokémon in your party share a primary type.
    - **Soul Link party rule** - Off / On *(Off)*. Warns on the Soul Link screen when a linked Pokémon is in your party but its pair isn't in your partner's (while connected).

---

## Game

### Global

- **Save Backups** - Infinite / Newest 10 / Off *(Newest 10)*. Always works, even with the PC & Saves module Off. Infinite: every save you make keeps a backup that is never deleted; saves the game makes by itself (autosaves, Transfer Box, PC, Battle Frontier) keep only their newest 10 (they were filling gigabytes on long games). Newest 10: only the newest 10 of each save file are kept (backups you named are never removed). Off: no new backups (named backups still work; old ones are kept). The Save menu also gains:
  - **Name the next backup:** gives that backup a label in the load-backup list.
  - **Open the save folder.**
- **Compressed save backups** - new backups are stored compressed, about a tenth of a save's size; "Load an older backup" reads them like before. **Compress old backups** (in the Save menu) shrinks the backups made before this; each one is checked before its old copy is replaced, and any it can't check is left as it was.
- **Debug Exclusive** - Off / On *(Off)*. On: Import/Export and other tools need Debug mode.
- **Dex Evolutions** - Credits Box / Entry Box *(Credits Box)*. On the Pokédex info page, the Run button shows the Pokémon's evolutions (levels, items, conditions). Credits Box swaps the sprite-credits box for evolution lines; Entry Box shows an evolution chart in the entry box.
- **Dex Sprite Select** - Off / On *(On)*. Each newly registered Pokémon or fusion asks which sprite to use.
- **Summary IVs/EVs** - Off / On *(On)*. The Summary's Skills page shows IVs, EVs and base stats next to each stat.
- **Speed-up** - Hold: holding the speed-up key plays at the Overworld or Battles speed. Toggle: each press (or RB on a controller) goes one step faster, up to the Overworld speed on the map and the Battles speed in battle, then back to 1x.
- **Quicksave** - Off / On *(On)*. Press S (or the key you set for it in the controls) on the map to save instantly.

### Per-save

- **Overworld Poison** - Off / On / On+Healing *(Off)*. On: Pokémon whose ability protects them from poison don't take poison damage while walking. On+Healing: abilities like Poison Heal restore HP instead.
- **Streamer's Dream** - Off / On *(Off)*. Makes several items free in the Kuray Shop, and makes Buy Box and the Shiny Gamble free:
  - Rare Candy, Master Ball, Max Repel, Rage Candy Bar.
  - Transgender and Mist Stones, Devolution Spray.
  - Every K-Egg.
- **PokeRadar+** - Off / On *(Off)*. Poké Radar chains never break at random.
- **Radar Chain Count** - Off / On *(On)*. With PokeRadar+, shows your chain count and the current shiny chance when the grass shakes.
- **Endless chains** *(always, with the Shinies module)*. PIF stops counting a Poké Radar chain at 40 and its shiny odds stop improving at 20. KIF keeps counting with no cap, and past 20 the shiny grass keeps getting likelier per patch of shaking grass: chain 20: 1 in 200 (PIF's best), 40: 1 in 112, 60: 1 in 63, 80: 1 in 36, **100: 1 in 20**, 150: 1 in 14, **200: 1 in 10**, 300: 1 in 5, and from 474 on every patch is shiny. How easily a chain breaks stays as in PIF. A message announces chains of 20, 40, 60, 80, 100, 150 and 200 with the shiny chance, and every change of the chance is written to `Logs/KIF_log.txt` with verbose logging.
- **Multi-Battle Radar** - Off / Same Species / Mixed *(Off, per save)*. PIF makes every Poké Radar grass battle 1v1. With this on and Battle Format 2v2 / 3v3 for wild battles, the radar Pokémon brings company. **Same Species:** the others are the chained species too. **Mixed:** the others are normal Pokémon from the area. Either way a won battle adds 1 to the chain, however many foes it had. Shininess is rolled for each Pokémon on its own: the shiny patch only decides the radar Pokémon, which can be in any spot; every other one rolls with the chain's chance, as if it had its own shaking patch.
- **Enable EvoLock** - Off / On *(Off)*. Lets you lock a Pokémon's evolution from the PC ("Kuray Actions > Lock Evolution"). A locked Pokémon won't evolve by any means until you unlock it. A padlock shows on its party panel and Summary.
- **Tutor.net** - Off / On *(On)*. Adds "Tutor.net" to the pause menu (by DemICE): every TM you own and every move tutor you've used, in one list. TMs are free to use. A tutor's move costs once, then stays unlocked forever.
- **Kuray QoL** - Off / On *(On)*. Adds four entries to the pause menu (they can't be used in the Elite Four, Mt. Silver and a few story areas):
  - **PC:** open the PC anywhere.
  - **Heal Pokémon.**
  - **Kuray Shop:** TMs, PP and Power items, Rare Candy, Master Ball, the Transgender and Mist Stones, Devolution Spray, Rocket Balls, K-Eggs, the Mint (changes a Pokémon's nature to one you choose), Scope Lens, Razor Claw and more.
  - **Held Items:** a second shop with held items PIF doesn't have, 6000 each:
    - Heavy-Duty Boots: entry hazards don't affect the holder. A Poison type still clears Toxic Spikes.
    - Covert Cloak: protects the holder from the added effects of moves.
    - Clear Amulet: other Pokémon can't lower the holder's stats.
    - This Gun I Found: ball and bomb moves do 1.2x damage.
    - Punching Glove: punching moves do 1.1x damage and make no contact.
    - Loaded Dice: moves that hit 2 to 5 times hit 4 or 5 times.
    - Throat Spray: Sp. Atk +1 after a sound move. Used up.
    - Blunder Policy: Speed +2 when a move misses. Used up.
- **Hatch to PC Prompt** - Off / On *(On)*. When an Egg hatches, asks whether to send the baby to the PC.
- **Kuray's Shenanigans** - On / Off *(On)*. Easter eggs around the secret "pizza" gender (a 1 in 256 roll). A pizza Pokémon shows a pizza icon in battle, its Attract works on anyone, and the Transgender Stone can make or remove pizza.

---

## Presets

- **Settings Presets** - 12 named slots. *Save* puts this save file's per-save settings (every module) into a slot, *Load* puts a slot's settings into the save you're playing, *Rename* names it. Set up a run once, then load it on every new game. Global settings are shared by all saves already; Randomizer settings have their own presets. Needs a loaded save.
---

## System

- **Increment Slider by** - 1 / 10 / 100 / 1000 / 10000 *(1)*. How far big sliders (like Wild Shiny Odds) move per press.
- **DEBUG** - Off / On *(Off)*. Turns on PIF's debug mode, with the Debug menu and debug options in the PC and party.

---

## Extras

New features that were never part of Kuray's Infinite Fusion 0.20.7. They sit in the same modules as KIF's features (switched in Options > Modules; their settings are in the Options sections).

### Battles

- **Move Effectiveness** - Off / On *(On, all saves)*. The Fight menu shows how well each damaging move works against the foe: a green ▲ (super effective), orange ▼ (resisted) or grey ✕ (no effect) on each move button, and "Super eff." / "Resisted" / "No effect" under the PP of the highlighted move. With several foes, the info box lists each one with its multiplier (e.g. "Gyarados x4", "Onix x0") and names too long for the box scroll like a car radio display. The button marker shows the best result. Uses the battle's real type rules (including KIF's type buffs). Abilities stay hidden until the battle reveals them: once a foe's Levitate, Flash Fire, Volt Absorb, Water Absorb, Wonder Guard (and similar) has popped up, its immunity shows as "No effect" for the rest of that battle (not against Mold Breaker). Air Balloon and Magnet Rise also show Ground moves as "No effect".
- **Gym Leader teams** - Normal / +1 / +2 / Full *(Normal, per save)*. Gym Leaders bring extra Pokémon to every battle with them (gym, rematch or story battle). The extras have the gym's type (in Remix and Expert, the type the leader's own team uses most; randomized gym types count), are fusions about as often as the rest of the team, are about as strong as the team, are evolved as far as their level allows and join at the team's average level. Never legendaries, repeats or banned Pokémon, and the same every time for a save. On randomized saves with random trainers, the Randomizer's *Leader team size* decides instead (the leaders' lines follow it even with Battles & Challenges Off).
- **Trainers keep their teams** *(always, Battles module)*. A trainer's Pokémon are rolled on the first fight (which ability a fusion gets, shininess) and kept for every rematch, so a Ralts fusion with Synchronize still has it later. Each trainer's rolls are saved with the save file.
- **Your Pokémon in gyms** - Normal / +1 / +2 / Full *(Normal, per save)*. Raises how many Pokémon you may pick before a Kanto Gym Leader battle (Full = your whole party). The picker still shows.
- With either setting on, the Kanto Gym Leaders say the real numbers ("I will be using three Pokémon, and you may use two."). At six they say "my full team" / "your whole team" instead of a number.

### Breeding & Fusion

- **Fusion Egg Odds** - PIF / Custom *(PIF, per save)*. Custom lets you set **Fusion Egg Chance** (0-100%, default 50): the chance that an Egg is a fusion when the parents have two different species. A fusion and a Ditto give that fusion at its earliest stage; otherwise the Egg is one part of the fusion.
- **Legendary Breeding** - Off / On *(Off, per save; shown under Head Legendary Breeding while that is On)*. Legendary Pokémon (and fusions with a legendary head or body) can breed with any Pokémon that can breed - no egg group or gender needed. The Egg is one of four results, 25% each: either parent, or either fusion of the two (Mewtwo + Vulpix > Mewtwo, Vulpix, Mewpix or Vultwo). With Ditto, the Egg is the other parent. Baby Pokémon still can't breed.

### Randomizer

Only on saves started as randomized saves: **Options > Game > Randomizer** (Randomizer module On). The same screen also replaces PIF's randomizer menu when you make a randomized save, and the Update Man's *Advanced options > Randomizer options* opens it too. In Oak's Lab, *Re-randomize Pokémon?* opens it as well, so you can pick a new seed before choosing your starter (the same seed always gives the same starters).

- **Seed** - an 8-character code (like `K7Q2-9XMA`). The same seed with the same settings gives the same randomized game (on the same KIF version and sprite pack). New random seed, type one in, or copy it.
- **Presets & sharing** - *Copy settings code* puts the seed and every setting on your clipboard as one line (paste it into Discord); *Paste settings code* loads someone else's. *Built-in presets* are ready-made settings to start from: First Randomizer, Gym Challenge, Item Hunt, Fusion Frenzy, Dungeon Crawl and Total Chaos (each says what it does before loading; every setting it doesn't name goes back to its default, and your seed is kept). *Save as preset* / *Load preset* use your own files in the `Randomizer/Presets` folder (saving over an existing name asks first; presets from earlier versions still load).
- **Spoiler log** - Off / On *(On)*. Writes `Randomizer Log - <seed>.txt` in the `Randomizer/Logs` folder every time something is shuffled: every Pokémon swap, route, trainer team, gym type, item and TM. *View spoiler log* shows it in-game (asks first; each part is built when opened); Up/Down scroll, Left/Right turn a page, Z jumps to a dex number or text.
- **Pokémon** - each part has its own switch:
  - *Wild encounters*: Off / Swap (each species becomes one other species everywhere) / Route (every route rolls its own) / Dynamic (every encounter rolls its own Pokémon on the spot, within the Strength range) / Dynamic Route (like Route, but a route rolls new Pokémon every time you enter it; the roll stays while you're on that map, saving and loading included, and follows the seed).
  - *PokéRadar*: the radar's route list matches what really appears (PIF used the Swap table even when wild Pokémon weren't swapped); radar-only rares are randomized too (Swap: what it became; Route: one per route; Dynamic Route: one per visit; Dynamic: any). Oak's aide on Route 24 finishes her field research in Dynamic (nothing repeats) and in Dynamic Route (once the visit is catalogued), with the quest points and reward.
  - *Starters* (Off / 1st stage / Any), *Static encounters*, *Gift Pokémon*.
  - *Trades*: Off / Swap (what the Pokémon became; fusion trades too) / Random (each trade rolls its own within the Strength range). The spoiler log lists every trade.
  - *NPC requests*: Original / Swapped *(default)* / Any. When a trade or quest asks for a specific Pokémon: Swapped = what it became (Swap mode; other modes accept any Pokémon), Any = any Pokémon. The NPC's lines name the new Pokémon; with Any they add "(Any Pokémon will do.)". PokéRadar rares are always asked for as what they became.
  - *Strength range* 0-999 (how close in base stat total a replacement must be; 999 = anything), *Legendaries*, *Custom sprites only*, *Fuse everything*.
  - *Monotype*: Off *(default)* / one of the 18 types / Random (rolled from the seed, told when the game starts). A monotype run: wild Pokémon (every mode and the PokéRadar), starters, static encounters, gifts and trades only pick Pokémon of that type when those parts are on, and so do K-Eggs. Outside events, a Pokémon without the type goes from the party to the PC; the party always keeps one (a starter of another type stays until one of the type joins), eggs stay until they hatch. A fusion counts when its own types include the type. A legendary becomes a legendary of the type, or any Pokémon of the type if there is none. Trainers keep any type, except Follow wild teams. It is part of a settings code (a number at the end) while On.
- **Trainers**
  - **Trainers** - Off / Random / Follow wild. Follow wild gives trainers the wild swap table (a trainer's Pidgey becomes whatever wild Pidgey became).
  - **Strength range**, **Custom sprites only** - as in PIF.
  - **References filter** and **Reference sets** - Off / On *(Off)*, and a list. PIF 6.9's filter: trainer teams only use sprites from the reference sets you pick (Reference sets opens PIF's picker; all sets until you choose). It needs Custom sprites only, which closing the page offers to turn on. It is part of a settings code while On; the picked sets stay with the save. Like Custom sprites only, it is ignored by Follow wild, Rival keeps his team, Fuse everything and Unfused Pokémon.
  - **Class themes** - Off / On *(On)*. Every Pokémon of a themed class has its type: Bug Catchers use Bug types, Swimmers Water types, Hikers Rock/Ground, and so on; *Class theme list* shows every class. Follows randomized types. Gym leaders use the Gyms page.
  - **Shuffle themes** - Off / On. Each class gets a random type instead (the same for the same seed); Type Experts keep theirs.
  - **Extra class themes** - Off / On *(On)*. Also themes the less obvious classes: Scientists, Bikers, Burglars, Jugglers, Robots, Roughnecks, Cue Balls, Aroma Ladies, Painters and Tubers.
  - **Rival keeps his team** - Off / On. Each Pokémon line in the rival's team gets one replacement line for every battle, at the same stage.
  - **Team size** - Same / +1 / +2 / Full. Extra Pokémon join at the team's average level. Not Gym Leaders (see Gyms).
  - **Fuse everything** - Off / On. Every trainer Pokémon is a fusion.
  - **Unfused Pokémon** - Normal / 25% / 50% / 75% / All. How many trainer Pokémon are plain, unfused Pokémon (Normal = the game's own odds, nearly all fusions). Fuse everything wins if both are on.
- **Gyms** - PIF's options (custom sprites only, gym types, rerandomize each battle), plus:
  - **Leader team size** - Same / +1 / +2 / Full: Gym Leaders bring extra Pokémon in every battle with them.
- **Items**
  - **Item mode** - Mapped / Dynamic. Mapped: each item always becomes the same other item. Dynamic: every item ball, gift and shop rolls its own item; the same spot always gives the same item for the same seed. TMs follow the mode too.
  - **Found items**, **Found TMs**, **Given items**, **Given TMs**, **Shop items** - each only changes its own part.
  - **Trainer held items** - Off / Random / Fixed. Random gives a new item every battle; Fixed gives each trainer's Pokémon the same item every time.
  - **Keep categories** - Off / On. Balls stay balls, medicine stays medicine, berries, held items, evolution items, gems, mail, battle items and TMs stay in their group.
  - **Keep shop basics** - Off / On *(On)*. Poké Balls and Splicers stay buyable.
  - **Banned items** - never a random result. Starts with the items that have no use in PIF (shards, apricorns, contest scarves, mail, flavour-only berries, ...).
- **Pokémon data** - changes the Pokémon themselves (fusions are built from their two parts, so they follow):
  - *Types*: Same / Random (each evolution family gets new types) / Dual (everyone gets two types); *Original type*: Allowed / Never.
  - *Moves follow type*: moves of the old type become moves of the new type at the same level with similar power (other moves stay). *TMs follow type* does the same for TM and tutor compatibility.
  - *Abilities*: Same / Random / Flavour (abilities themed on the Pokémon's types) / Bound (only abilities Pokémon of its types have in the base game). *No self-harm* never gives Truant, Slow Start, Defeatist, Klutz, Stall, or weather that hurts the Pokémon's own type.
  - *Base stats*: Same / Shuffle (same numbers, new order) / Total (random spread, same total) / Chaos (every stat 1-255). *Chaos safety*: Off / Total (evolving never lowers the total) / Each stat (evolving never lowers any stat).
- **Evolutions** - Same / Random: a Pokémon that evolves turns into a higher stage or a Pokémon that doesn't evolve, at the same level or with the same item. *Type-themed*: the evolution shares a type.
- **Exclusions** - lists of Pokémon, moves and abilities the randomizer never picks (A: ban/unban, L/R: page, Z: clear all). Bans only affect what the randomizer picks; parts that aren't randomized keep their normal Pokémon.
- **Entrances** *(beta)* - the doors of Kanto lead somewhere else. Every door between an outdoor map and the place behind it (gyms, Centers, marts, houses, caves, towers, gates, tunnels, the Mansion, the League building, Victory Road) can be shuffled; the game only uses a layout it has checked can be finished: starting in Pallet Town and using the badges, HMs, key items and story events each reachable place gives, the Hall of Fame can be reached. Pallet Town's doors, the S.S. Anne, the Safari Zone areas, elevators, stairs inside buildings and cutscene teleports stay as they are.
  - **Entrances** - Off / Simple / Full. Simple keeps the two ends of a gate or two-sided cave on the same gate or cave; Full shuffles every door on its own.
  - **Which doors** - Dungeons (caves, towers, forests, gates, tunnels) / Buildings (Centers, gyms, marts, houses) / Everything / Custom.
  - **Door kinds** - opens a page with one On/Off per kind of door: Pokémon Centers, Gyms, Marts and shops, Houses, Other buildings (hotels, museums, labs, harbors...), Gates, Caves and dungeons. Opening it sets Which doors to Custom, which shuffles only the kinds that are On.
  - **And Johto?** - Off / On. On: Johto's doors (103: Goldenrod, Ecruteak, Violet, Azalea, Blackthorn, the Ruins of Alph, the route gates...) join the shuffle, mixed with Kanto's - a Kanto door can lead into Johto and back. Layouts stay checked the same way. Johto doors behind story events the logic can't see yet (Olivine, Route 38-39) stay as they are.
  - **And Sevii?** - Off / On. On: the Sevii Islands' doors (33: the Pokémon Centers, harbours, houses, Ember Spa, the Battle Tower and Factory, Ruby Chamber, the Old Shipwreck, Berry Forest, the Rocket Warehouse...) join the shuffle too, mixed with Kanto's (and Johto's when that's on). Layouts stay checked the same way: the Seagallop Pass, Surf, Dive, Brine Road's currents and the Old Shipwreck's Wailmer Pail jump are all taken into account.
  - **Coupled** - Off / On *(On)*. On: going back the way you came returns you to where you were. Off: the way back may lead somewhere else again.
  - **Door hints** - Off / On. The first time you use a shuffled door, a line names the door you came out of and the place it belongs to (after that it's in the Entrance log).
  - **Door signs** - Off / Corner / Above door. Facing a shuffled door you've already used shows where it leads ("To: Cerulean Gym"), in the top-left corner or just above the door. It goes away when you turn or move.
  - **Start** - Pallet / Random town / Random map. Oak's parcel errand is skipped: once you have your starter, the next door you take hands you the Pokédex and five Poké Balls (as Oak would) and leads into a random Pokémon Center (in a town, or anywhere in Kanto), which becomes home. The layout is made at that moment and checked from there. New games only.
  - **Level scaling** - Off / Trainers / Trainers + wild. Trainers are as strong as the ones you would normally meet at that point of the game: the game measures how far into the reachable world each map sits (in vanilla and in your layout) and scales every trainer on it along the vanilla level curve - a gym you reach first has low levels, an Elite Four reached early is weaker (moves learnt by level follow, hand-picked movesets stay). Near your start nothing outlevels a fresh starter: on the places you can reach with nothing, no Pokémon is above level 6 at the start or one door out, and that cap rises by 2 for every door after that; trainers within one door of the start are also never above your strongest Pokémon. Progress is measured from where your journey started (Pallet Town or the random start Center). *Trainers + wild* scales wild Pokémon the same way: grass, water, fishing and overworld legendaries.
  - **Return to Pokémon Center** - in the pause menu while Entrances are shuffled: a free trip back to the last Pokémon Center you used (asks first; not offered inside that Center, in the League, the Safari Zone or the Bug-Catching Contest). Shuffled doors can drop you somewhere the normal game never would - below a one-way ledge, in a gym puzzle before you have Strength - so a bad spot is never the end of a run. If that Center is itself a dead end for now (a shuffle can put one in a pocket you can't leave yet), it says so and takes you home instead - Pallet Town, or a random start's first Center - which is always a way on. Each use is noted in `KIF_entrance_returns.txt` in the save folder (where you were, your last doors) so such spots can be found and fixed.
  - **Entrance log** - the Town Map with a line for every shuffled door you have used: from the door's own town or route to where the place behind it really belongs (purple = caves, gates and towers, yellow = buildings). Newest first: Up/Down walk the doors one by one (the map follows, the door's name and where it led are shown below), A opens the same list as text, Left/Right look at the door's end, then where it led, then the whole line; B goes back. The top shows how many you've found and how many are left. With Entrances on, the Town Map opens the Entrance log (once you've used a door), and the Fly / Teleport map shows the same lines - the ones at the town under the cursor light up red; flying works as usual. The spoiler log's *Entrances* part lists the whole layout by sphere: sphere 0 is what you can reach with nothing, sphere 1 needs a badge or key item found in sphere 0, and so on.
  - A new game shuffles when the intro ends; on a randomized save it happens at Randomize now. Same seed and settings = same layout: Randomize now keeps your doors (and what you've found) unless the seed or a door setting changed. Every layout reaches everything the normal game reaches, and both ends of every shuffled door. In *Simple*, a gate's or cave's doors always move together.
  - **Randomize now mid-run** is checked from where you stand with what your save really has: the new doors must be beatable and reach everything from there.
    - Everything you can walk to right away is capped at your strongest Pokémon's level (+2 per door further), and trainers one door away are never above your strongest Pokémon.
    - If no layout works from your spot, your doors stay as they are and the game says so. Turning Entrances Off is refused where the normal doors couldn't finish from there.
    - If no finishable layout is found (rare), doors stay normal and the game says so.
    - The insides of dungeons and Fly spots are later batches.
- **Archipelago** *(beta)* - play KIF in an Archipelago multiworld. Kanto's item balls, gifts and the 8 gym badges are checks (trainers too, with Trainersanity), and the goal is the Hall of Fame. Put `kif.apworld` in Archipelago's `custom_worlds` folder, connect with the **KIF Client** (it asks once for the KIF game folder), then open the pause menu in a save and choose **Archipelago** to link it (the entry shows once the client has connected). Other saves play as normal. Items you receive arrive on the map when nothing else is going on; checks found while the client is closed are sent when it connects. A linked save uses the slot's randomizer settings, seed and difficulty; Entrances are off and found items aren't randomized, because Archipelago places them. yaml options: League badges (0-8), shuffled badges, Trainersanity (0 to every Kanto trainer), field moves without badges, Exp modifier, minimum or guaranteed catch, starting money, a free Fly town, DeathLink, game difficulty, and KIF's randomizer settings. **Dexsanity** (yaml `dexsanity`): registering a Pokémon as caught in the Pokédex sends a check (100 random species by default, up to all you can get before the Hall of Fame; catching, hatching, evolving, trades and gifts all count, and a fusion counts for both of its Pokémon), plus a check every 10 Pokémon registered. It needs the normal wild Pokémon: linking is refused while wild Pokémon are randomized, or when the save plays Classic and the game was made for Remix (or the other way round). Pokémon the save already has are sent when you link.
- **Pinkan Island** is left as in PIF: its wild Pokémon, bosses, gift Pokémon, trainers, items (HMs and Pinkan Berries included) and levels are never randomized, whatever the settings, so the Team Rocket / police quest can always be finished. Archipelago never makes anything there a check.
- **Randomize now** - applies the settings mid-game (asks first; your party and boxes stay).
- **Settings wait for Randomize now** - changing a setting on a randomized save doesn't change your game until you randomize. Changed settings are marked `*`, and the Randomize now button shows how many. Leaving the screen with changes asks: *Randomize now*, *Keep for later* (they stay marked next time, the game keeps the old ones), or *Undo changes*. The new-game setup works as before. (The Spoiler log switch is the one setting that applies at once.)

### Interface
- **Frame rate** - 40 / 60 / 80 / 100 / 120 / Match monitor *(40, global, experimental)*. The game still runs at PIF's 40 steps a second, so all timing (walking, events, battles, menus, key repeat, play time) is exactly as in PIF. Above 40, extra frames are drawn in between, showing the overworld part of the way from one step to the next (camera, characters, shadows, weather), so walking and scrolling are smoother. Battles and menus look the same as at 40. Match monitor uses the screen's refresh rate (up to 120, the engine's limit). If the computer can't keep up, the rate steps down by itself and tries again later.
- **Skip intro** - Off / On *(On, global)*. On: the game starts at the title screen without the opening movie (Gengar and Nidorino). The title screen and its music stay.
- **Title screen** - Living / Simple / Classic *(Living; Simple on phones; global)*. Living: Pokémon wander through a slowly scrolling world (a grassy field, a beach, a forest) behind the title menu: Play (the save selection, unchanged), Options, Mods, Links, Quit. Diglett dig, birds fly over, and now and then two Pokémon meet and fuse: a flash, then one walks on in the other's colour, with the fusion's battle sprite above it when that sprite is on your computer. Simple: one still picture behind the same menu. Classic: PIF's own title screen. Part of Graphical Changes: with that module Off, the title is PIF's.
- **Mouse** - Off / On *(Off, global; not on phones)*. Options > System > Controls. In menus, pointing at an entry selects it, left click confirms, right click goes back, and the wheel scrolls. A left click also moves a message on. This works in choice boxes, Yes/No, the pause menu, the Bag, the party, the Summary page tabs, PC boxes, the battle menus, the load screen, the title menu, Options and EV allocation (click the left half of a stat for -, the right half for +). On the map, left click a tile and you walk there, going round walls, people and water (and over ledges only downward), and taking stairs and bridges the way you would with the keys. Click a person or object and you walk up to it and talk to it (next to water or a tree, a click on it Surfs or Cuts, like pressing the confirm key). Hold the button to keep walking toward the pointer. Any key or a new click stops the walk. Nothing happens while an event or message is running. The pointer hides after a few seconds without moving. Off while the Mouse UI mod is installed and on, and with Classic KIF.
- **Click to move** - Off / On *(On, global; shown while Mouse is On)*. Options > System > Controls. Off: clicking the map does nothing, and the mouse works in menus only.
- **Touch controls** - Off / On *(Off, global; phones only)*. Options > System > Controls. Taps work like Mouse clicks: tap an entry to choose it, tap the map to walk there, tap a person to walk up and talk. JoiPlay's on-screen buttons keep working alongside. **Tap to move** - Off / On *(On; shown while Touch controls is On)*: Off keeps taps in menus only.
- **Multiplayer** - Off / On *(Off, global, experimental; PC only for now)*. Options > System > Multiplayer. Everyone needs KIF 2.0.0 or newer: a game on this version can't connect to an older build. On adds **Multiplayer** to the pause menu: play with a friend game to game, with no account and no server.
  - One of you picks **Host a game**: the game opens a port on your router by itself (UPnP or NAT-PMP) and shows a join code such as `KIF-SC07-21YC-QDGP-4RV4-NK` (Copy code puts it on the clipboard). The other picks **Join with a code** and types or pastes it. A typo in the code is caught before connecting. When someone joins, the host is asked "Let <name> join?". **Find on this network** lists games hosted on the same home network, no code needed. **Join by address** is for VPN tools such as Tailscale or ZeroTier: type the address, then the code.
  - With Steam running, the menu also has **Host on Steam** and **Join a Steam friend**. The host gets a friends-only Steam lobby and picks **Invite a Steam friend**: Steam's invite window opens, or, when Steam's overlay can't show in the game window, a list of your online Steam friends. The friend accepts the invite in Steam (their game asks before joining), or picks **Join a Steam friend**, which lists friends hosting KIF. If the friend only joined someone else's game, the game says so instead of joining it. Before joining, the game says what differs from yours (KIF version, game mode, difficulty, mods). Steam carries the connection, so no router port is needed. Steam friends see you as "Playing Spacewar" (Valve's test app) while Multiplayer is On. Without Steam (phones, or Steam not running) these rows don't show.
  - If your router can't be opened, or your internet provider shares one address between many homes (common on mobile data and Starlink), the screen says so and offers: your friend hosts instead, open port 52411 by hand (with steps; if Windows keeps that port for itself, as it can with WSL, Docker or Hyper-V, the game hosts on port 42411 instead, and the screen and the code show it; if your router doesn't answer the game at all, your code is for your own network, so your friend picks **Join by address**, types your public address, then your code), or a **relay** (a PC someone in the community runs with `Tools/kif_relay.rb`; KIF has none built in).
  - Once connected you can **Send hello**, open **Soul Link** (see Nuzlocke), or pick **Fight together** (both of you pick it, or say yes when asked): a wild or trainer battle either of you starts while the other is on the same map and free becomes a double battle, one Pokémon from each of your own parties (2v1 against one Pokémon, 2v2 otherwise; a trainer sends out two at once). The game that started the battle runs it; the other picks its own moves, switches, items and balls on its own battle screen. Settings that change the game (wild shiny odds, trainer shinies, difficulty, AI, battle mechanics) are the Multiplayer host's in every shared battle, so both of you see the same Pokémon; the look of the battle (EBDX or classic, animations, shiny colour style) stays your own.
  - Each of you gets your own Exp (shown at the end of the battle), prize money and Pokémon you catch, and your own Nuzlocke rules apply to your own team. Your menus show your friend's pick for the turn (such as "Alex: Water Gun -> Pidgey" or "Alex: not chosen yet"), and until both of you have picked, B while waiting lets you change yours. When both of you throw a ball the same turn, the one who started the battle throws first; if that ball catches, the other ball isn't used.
  - **Co-op: hold attacks for a ball** - Off / On *(On, the host's counts)*, under System > Multiplayer: a ball thrown at a wild Pokémon holds the other player's attack on it that turn.
  - When the battle's starter picked a team for a gym (Your Pokémon in gyms), the other player brings as many: their first Pokémon that can fight. Both of you hear the starter's battle music. In a wild battle, running takes only you out (your Pokémon keep their HP) while your friend fights on. If all your Pokémon faint, you black out after the battle even when your friend wins it. Nobody is healed after. A friend's shiny Pokémon use the shiny colours of the game that rolled them.
  - **Use partners' sprites** - Off / On *(Off)*, under System > Multiplayer: On shows your friend's Pokémon with their sprite picks, and a sprite you don't have is sent by their game and kept in KIF_PartnerSprites in your save folder; Off always shows your own sprite picks.
  - If a player doesn't choose in time (90 seconds, or the host presses B) or the connection drops, the game picks for that player's Pokémon. Mods can share their own data with your friend's game over the same connection (only mods both of you have).
  - While connected you see each other on the map: when your friend is on your map (or a joined map on screen), their player shows with their outfit, hair and hat, walking, running, biking, surfing and jumping as they do, with their name above and an icon for what they're doing (talking, in a menu, in the Bag, with their Pokémon or the PC or a team pick, in a battle, trading). They walk through you and everything else, and start no events. The Multiplayer screen says which map they are on.
  - The code's key is never sent, and a recorded connection can't be used to guess it. Messages are signed and hidden, so nobody in between (not even a relay) can read or change them. Windows asks once whether the game may use the network the first time you host.
  - **Battle a friend (PvP)** - while connected, **Challenge <name>** on the Multiplayer screen asks your friend for a friendly match: single, double or triple, how many Pokémon each (you pick which ones), and an optional rule that sets every Pokémon to level 50 or 100. Your friend answers at a quiet moment on the map. In a lobby of three the Challenge row lists the other two players, and any two can fight; the third plays on as usual. The game of whoever asked runs the battle (with the Multiplayer host's settings), so only battle friends you trust. When two guests fight, the host's game passes their messages on and could read or change them: friends only. You each fight with copies of your own Pokémon, picked from your party: no Exp, money, catches or Bag, and nothing in your save changes (no Nuzlocke deaths, Soul Link events, evolutions, autosave or blackout, and no DeathLink). Run forfeits. A player who doesn't choose in 60 seconds has that turn picked by the game, and one who gives no pick (a move, or a replacement) 2 turns in a row forfeits the match; a player whose connection drops, or who sends nothing for 30 seconds, loses. The game that runs the battle checks your friend's team (stats worked out there, EVs capped, no move, ability or item it doesn't have) and your friend's game plays the battle from the other side. Auto-Battle is not part of it.
  - **Co-op: bigger trainer teams** - Off / On *(On, the host's counts)*, under System > Multiplayer. When you fight a trainer together, the trainer's team grows with the players: twice the Pokémon for two of you, three times for three. The extra Pokémon are the same on every playthrough and keep the trainer's theme: the same level, a shared type, a similar strength, and fusions with a custom sprite. The Exp is split by the same number, so a battle gives the same in total. Not used in Randomizer or Legendary mode saves, Self-Battle or the Endgame Challenge; Gym Leader extra Pokémon do not stack on top.
  - **Trade with a friend** - while connected, **Trade** on the Multiplayer screen (or yes to your friend's question on the map): each of you offers one Pokémon from the party or the Boxes and sees the other's offer (species, level, shiny, nature, ability, item, moves, and a Summary). When both of you confirm, the two Pokémon swap in PIF's trade scene (trade evolutions happen there) and the game saves. Either of you can cancel until your own game has swapped; a cancel or a lost connection before that leaves both games as they were. A trade is never applied twice. If one game quit before it saved, the next connection undoes that trade for the player whose save does not have it. A Pokémon linked in Soul Link can't be traded.
  - **Players** - 2 / 3 *(2, global)*, under System > Multiplayer. At 3, a game you host takes up to two friends. They join with the same code (or a Steam invite); the code is new once a friend leaves, and the Multiplayer screen has **Add a player** and **Remove a player** for the host. You see both friends on the map. Any two of you can trade, any two can link in **Soul Link** (pick Link with a player), and either friend can challenge the host. **Fight together** works by player: with all three of you saying yes on one map, a wild battle is a triple (3v3, 3v2 or 3v1) and a trainer comes with a team three times as big; each of you picks your own moves and gets your own Exp, prize money and catches. Allies are named in the battle text ("Alex's Pikachu"). Two trainers who spot all three of you at once, or a scripted pair, are fought one after the other, each as a triple. If a friend's connection drops, the game plays their Pokémon and the battle goes on. A game through a relay takes one friend. PC only for now.
- **Animated sprites** *(always on)*. A sprite drawn as an animation strip (its frames side by side) moves in battle, at 10 frames a second (the first 48 frames). Everywhere else it shows its first frame instead of the whole strip. Shinies coloured by PIF's Improved Shinies palettes always show their first frame.
- **Soft reset (F12)** *(always on)*. Starts the game again as if you closed and reopened it. Unsaved progress is lost, as with any soft reset.
- **Map load cache** *(always on)*. Walking back and forth between connected maps no longer reloads the next map's tileset each time it comes into view (PIF did, ~60 ms each time, a visible hitch). The last few tilesets and animated tiles no longer on screen are kept.

- **Fusion Screen** - Off / On *(On, all saves)*. The DNA Splicers' preview shows, for both fusion orders, the fusion's name, types and the stats it will really have once fused (its fused level, the body's EVs and nature, the averaged IVs - or the higher ones with Super Splicers - and every setting that changes stats or types, such as No-EVs / Max IVs modes, custom fusion base stats, the self-fusion boost and Dominant Fusion Types). The higher stat of each left/right pair is green when the two base stats differ (with equal base stats the numbers only differ by the body's nature and EVs, which you pick after fusing); the bars and "Base total" show the base stats. Press **A** on a fusion for **Change Body / Change Head / Confirm**. Change Body or Change Head lists that part's current form and every later evolution (branches included), tagged Stage 1, Stage 2 or Final; the preview follows the cursor, and the other side mirrors the change so both orders stay comparable. Confirm always fuses the Pokémon you have now (it reads "Fuse <name>" while you're previewing an evolution). With Fusion Preview Off, a fusion you haven't seen is a silhouette: green when it has a custom sprite (from the sprite sheets or a sprite you imported), grey when it's an autogen.
- **Battle Info** - Off / On / No button *(On, global; always available, in no module)*. While choosing Fight / Bag / Pokémon / Run, choose **INFO** (a small tab above the left end of the command box; a 5th button with EBDX) or press **Z / Shift**. The top row lists every Pokémon on the field, then **Field**, **Speed** and **Log** (Left / Right). Each Pokémon has three pages (Up / Down): **Stats** (stat changes with their multiplier and your Pokémon's resulting stats, current types, HP and status, ability, held item, effects with turns left such as Taunt, Encore, Leech Seed, Substitute or the Perish count), **Abilities** (its ability and any extra abilities a mod gives it, such as KIF: Elite Redux's innates, each with a description; *Worked this battle* marks one that has triggered) and **Moves** (type, category, power, accuracy and PP; for a foe's moves, how often it has used them). On **Abilities** and **Moves**, press Use (C / Enter) to put a cursor on the list, Up / Down to choose, and Use again to read the full description (for a move also its type, category, power, accuracy and PP); Up / Down scrolls a long one, Back closes it. A row shown as ??? can't be opened. **Field** shows weather, terrain, Trick Room and the other rooms, Gravity, screens, Tailwind and hazards on each side, Future Sight and Wish; **Speed** lists who moves first this turn (Trick Room, Tailwind, paralysis and items counted), with each Pokémon's Speed this turn, foes' included; **Log** lists every message and ability pop-up of the battle so far by turn, newest at the bottom (Up / Down scrolls back), with a green dot for lines about your Pokémon and a red one for lines about the foe's, so pop-ups that went by too fast can be read. A foe's held item shows as ??? until the battle reveals it. Works in PIF's battle screen and with EBDX. *No button* hides the INFO tab/button and keeps only Z / Shift.
- **Foe Info** - All / As seen *(As seen, global; saves from 1.2.3-1.2.9 are switched to As seen once)*. **All**: Battle Info lists a foe's abilities (a mod's too, such as KIF: Elite Redux's innates) and all its moves from the start of the battle, as in Elite Redux. **As seen**: they show as ??? until the battle shows them (an ability's pop-up or a message naming it, a move once it is used).

## System (Extras)

- **Sprite import** - an `Import Sprites` folder next to InfiniteFusion.exe. Drop sprites in any shape - loose .png files, a sprite pack folder, folders inside folders, a .zip (or .rar / .7z) - and the next start-up *moves* every sprite to where the game reads it (base sprites, fusions into `indexed/<head>/`, triple fusions, sprite sheets). A progress screen shows while this runs. An archive is deleted once its sprites are in (Options > System > Imported Archives: Keep moves it to an `Imported archives` folder instead), and what else it held (icons, outfits, credits) is not kept. Sprites you already have are dropped quietly; ones that differ are held and you're asked once: "Keep the ones I have" or "Use the new ones". A pack's egg sprites are older than the game's, so those are dropped without asking (eggs the game doesn't have are still installed). PIF's own "Sprites to import" folder works the same way. Single sprite files are now read *before* sprite sheets (PIF 6.8.2 only read base sprites from downloaded sheets and remembered a fusion's first pick), so old KIF-style packs work again.
- **Sprite File Cache** (Options > System) - Permanent / Per Session / Off *(Permanent)*. A sprite that comes from a single sprite file is decoded once and remembered, like the Shiny Cache: Permanent also keeps a small copy of the decoded pixels in `Cache/KIFSprites`, so even the first look at a Pokémon in a new session is instant; Per Session forgets at close; Off decodes the file every time it is shown (some files take 40 ms and more, which showed as a short pause when the PC cursor or the party reached those Pokémon).
- **Updates** (Options > System) - Stable / Beta / Off *(the channel of the version you installed)*. At start-up KIF checks for a newer version and asks: **Update now / What's new / Later / Skip this version**.
  - Update now downloads only the files that changed (not the whole game), with a progress bar (B cancels; what was downloaded is kept for next time).
  - The game then closes, a small "KIF update" window moves the new files in, and the game starts again and says it was updated.
  - On a phone (JoiPlay, Kirin) the game moves the new files in itself and then asks you to close the game and open it again; if it was closed while moving them in, the next start finishes the update.
  - Saves, Mods, Logs, Import Sprites and sprite packs you installed are never touched.
  - Old sound files that a shipped file of the same name in another format replaced (e.g. a .wav beside the new .ogg, left by installing over an older version) are removed once per version.
  - **Check for Updates** looks any time. Beta gets new versions before Stable does.
  - If the game folder can't be written to (e.g. Program Files), it tells you where to download the new version instead.
  - **Test Code** (Options > System) - for invited testers. Paste the test code you were sent (Paste, or Type the code, then Use this code); KIF checks it and sets Updates to **Test**, which offers test builds (numbered like 1.2.3-test.1). The code is kept only in the save folder and shows as github_pat_... and its last 4 characters (a typed code is hidden while you type; a pasted one is taken off the clipboard once it works). Test builds need a game folder KIF can write to: a phone or folder where KIF can't update itself says so. Test Code again shows **Leave Test builds** (removes the code, Updates goes back to Beta; the next Beta newer than your test build is offered) and **Enter a new code**. A code that stops working (cancelled or run out) is said plainly at start-up, with the offer to go back to Beta; an update it cut off changes nothing.
  - **Update history** (Options > System) - every KIF version's notes, newest first. Pick a version, then **Overview** (the short notes) or **Full notes** (every change you can notice). Up/Down scrolls a line, Left/Right a page; the mouse wheel scrolls too, a click or tap on the upper or lower half of the text turns a page, and one on the title closes it. After an update, "KIF was updated" offers **What's new** (the notes of every version since the one you had) and **All updates** (this list). The same notes are in [CHANGELOG.md](CHANGELOG.md).
- **No start-up announcement** - PIF's load-screen message ("Pokémon Infinite Fusion 2 is now available!...", sent by PIF's server) and its "Version X is now available, use the installer" prompt are not shown; KIF's own updater tells you about KIF's versions instead.
- **KIF_log.txt** - one short log per session in the save folder (the last one becomes `KIF_log_previous.txt` at start, so a crash's log is kept). Versions and folders, what the game has to show sprites with (sprite files, sheets, Download data), sprites that came out as "?", everything KIF reports (Entrances, sprite import, failures), crashes with the last maps visited. It also notes the engine, screen and controller, mod versions, each save loaded (map, play time, Randomizer code, settings changed from default) and saved, how long the start-up downloads took, and the battle at a crash. Repeats are counted instead of written, 200 KB at most; "Session ended" means the game closed normally. Send it with a bug report.
  - **Verbose logging** (for testing): put an empty file named `verbose.txt` in the `Logs` folder (or start in debug mode). The log then also notes every map change, start-up timings, Auto-Battle choices, Poké Radar chances and mod details, up to 2 MB. Delete the file to go back to the short log.
- **Phones (JoiPlay)** - when the game folder can be written, updates work as on a computer (see **Updates**). When it is read-only:
  - KIF never downloads or installs an update there. At start-up (when Updates isn't Off) and from Check for Updates it says "KIF x.y.z is out", offers What's new, and copies the link to the release page (https://github.com/cody-png/codybeta/releases/latest). At start-up it says this once per new version. Install the full new version to update.
  - Mods aren't installed or updated from the catalog on a phone. The game lists the new versions (once per new version at start-up) and you replace the mod's folder by hand.
  - What KIF writes into the game folder on a computer goes to the save folder instead: the shiny and sprite caches (`Cache/`), the Randomizer's `Logs` and `Presets`, and update downloads. Logs already did this.
  - Put sprites to import in `Import Sprites` inside the save folder, and mods in `Mods` inside the save folder (KIF makes both folders). Mods in the game's own `Mods` folder still load. Only single sprite files can be imported this way (base sprites and fusions); sprite sheets, triple fusions and eggs need a writable game folder.
  - Frame rate offers 40 and 60 only. Key hints name the gamepad buttons (A, B, C, X, Y, Z, L, R). A change of speed, Auto-Battler or Loop Self-Battle shows for two seconds at the top of the screen, since there's no window title.
- **Mod safety** (Options > System) - A mod is a Ruby program that runs inside the game with the same rights as the game and as you, so KIF cannot lock a mod in a box. KIF checks every mod, shows what it says it needs, stops the common risky actions a mod did not ask for, and keeps a record. That catches honest mistakes and common tricks, not a determined attacker: only install mods you trust. Turn a mod Off, or delete its folder, to remove it. The guide for mod makers and players is `Data/KIF/MODDING.md` in the game folder.
  - **Mod scan** - each mod in Options > Mods has a badge (OK, CHECK, RISK, NEEDS OK or TAMPERED) from a plain-words scan of what its code does: programs, native code, internet, files, eval, Marshal, hidden code, links. The USE menu of an installed mod has **What it can do**, **Blocked actions**, **Allow anything** and, for a mod KIF is holding back, **Review and allow**. A mod that scans red does not start until you allow it. Mods you already had are left as they are; new, updated and changed mods are scanned, and an install or update that the scan flags asks first. A held mod, or an action the guard stopped, gets one notice on the map per start.
  - **Mod protection** - Off / Normal / Strict / Warn only *(Normal, global)*. Normal stops a mod from starting programs, using the internet or changing files it did not ask for in its mod.json. Strict also stops it from reading your computer's settings or clipboard unasked. Warn only notes what mods do and stops nothing; Off does no checks. **About mod safety** shows the explanation above in the game.
- **Mod API** - mods react to the game through events (61 of them, with the fields a handler may read or change), hook any game method, add menu rows, items, shops, encounters, evolutions and text, keep their own saved data, run timers, and use safe helpers for files, web and JSON. A mod lists what it needs (permissions and api_version) in its mod.json. Mod errors are kept inside the mod: a failing handler is switched off for the session and logged. The full list, with worked examples, is in `Data/KIF/MODDING.md`.
  - **Mod Dev mode** - Off / On *(Off, global; Options > System > Mod safety)*. On adds strict API checks that log a backtrace for misuse, timings per handler, a trace of the last events, method-collision logging and hot reload. A **Mod tools** button then offers Hooks and events, Reload a mod, Reload all mods, Make a new mod (writes a starter mod into `Mods`) and Write API reference (`Logs/KIF_API_Reference.txt`).
- **Save folder** - KIF keeps its saves in `%APPDATA%\KIF` (`KIF Savefiles` shortcut), apart from old KIF's `%APPDATA%\kurayinfinitefusion` (`Old Savefile location` shortcut). On the very first launch, if the old folder has saves and the new one has none, the game offers once to copy them over (copied, so old KIF keeps its own; save backups stay in the old folder).

---

## Elsewhere in the game

These features have no option of their own.

- **Glossary** (pause menu, or A or Space in the Pokédex list, Y on a controller): look up Pokémon, abilities, moves, items, types, settings, trainers and help pages (missing sprites, fusing, breeding, multiplayer, being stuck in the story and more).
  - Search forgives typos and half-typed words, and takes several names at once: "snorlax thick fat", "electric ground". Pokémon and items this game doesn't have say so.
  - A typo that could be two names offers both: "dragonize + dragon" opens Draconize with Dragon, then Dragonite with Dragon.
  - Names picked together show what each one does, what two abilities do alone and together, and when an ability's same-type bonus adds nothing because the Pokémon already has the type.
  - Places follow your save, with its mode and randomizer. If the randomizer rolls Pokémon as you play, it says so instead of guessing. On a randomized save it asks once before it shows where wild Pokémon are, and once before trainers' teams.
  - Pokémon: where to find them (grass, water, rods, Poké Radar, roaming, gifts and trades with what they ask for), base stats, evolutions and abilities. A Poké Ball marks the ones you caught, a white dot the ones you saw. A seen Pokémon's page opens its Pokédex entry.
  - Trainers: the teams of the Gym Leaders, the Elite Four, your rival and the story's bosses, as your save's mode and settings make them.
  - Settings: what each choice does, the one you have now, and a row that opens it in Options.
  - Battle numbers are measured in a hidden test battle with the game's own rules, mods included.
  - Z or Shift (X on a controller) on a name keeps it, so you can pick another one and see them together, up to five.
  - Mods can add help pages with `KIF::Glossary.add_help`. The mods you have installed and their settings are in the search too.
  - Part of the Information module.
- **Training Blissey** (in every Pokémon Center, on the right): attack it to see the damage of each move, and how it compares with the last one.
  - Set it up any way you like: types, ability, item, stats, HP, status, a move it uses each turn, weather, terrain, crits and the damage roll. It starts with none of these, 100 in every stat, and only sure crits.
  - Run opens a menu during the battle: Go on, Change Blissey, Start over (heals your team and gives items back) or Stop training.
  - It never faints and its HP come back every turn, so a battle lasts as long as you want. Switching works as usual, and there is a double battle.
  - Damage from delayed attacks and other effects (poison, traps) is shown at the end of the turn, with the turn's total.
  - Healed copies of your team fight. No EXP or money, items and PP aren't used up, and challenge rules don't count.
  - Part of the Battles & Challenges module.
- **PC > a Pokémon > Kuray Actions** (also in the party menu):
  - Export, Export All Pokémon.
  - Lock / Unlock Evolution.
  - **Shiny Gamble:** $1,000 (free with Streamer's Dream) for a 1 in Shiny Gamble Odds chance to turn the Pokémon shiny. Gambling an existing shiny re-rolls its colours.
  - **Sell Shininess:** +$1,000; the Pokémon becomes normal again.
- **PC box menu** (select the box name):
  - Lock Sorting / Lock Exporting.
  - **Buy Box.**
  - **Sort / Sort (all Boxes):** 26 criteria, normal or reverse order.
  - 160 extra wallpapers.
  - **Battle:** a Self-Battle against random teams from the box, the whole PC or an exported-Pokémon folder.
  - Export this Box, Export All, Import, Import Randomly.
- **Multi-select in the PC:** Battle Selected, Export, Release.
- **Import / Export:** Pokémon are saved as files in the **ExportedPokemons** folder next to the game, so you can share them. Exports from old KIF, including the KIF Pokémon Bank, can be imported.
- **Items:**
  - **Transgender Stone:** choose a Pokémon's gender.
  - **Mist Stone:** evolves into the evolution you choose, including the head or body of a fusion.
  - **Devolution Spray:** devolves a Pokémon, choosing head or body for a fusion.
  - **Rocket Balls.**
  - **Perfect Ball:** always maxes two different IVs.
- **Bag > a TM or HM > Who can learn:** lists every Pokémon that can learn the TM's move, in Pokédex order, with your party and PC Pokémon that can learn it at the top. The first row switches **Show: All / Seen / Caught** (your Pokédex). A fusion can learn a move if its head or its body can. TMs are not used up: you can teach them again. **Search TMs** (same menu) lists every TM and HM in the game by move name, also ones you don't have yet; choose one to see who can learn it. Up / Down scroll, Left / Right turn a page; the mouse and touch work too.
- **K-Eggs** (Kuray Shop): Random, Sparkling, one per type, Fusion, Base (never a fusion), Legendary, Hoenn (Hoenn Pokémon only), and tier eggs.
  - Every egg gives 10x your Wild Shiny Odds, except Sparkling (40x).
  - The tier eggs are Starter, 1-8 Badges and Elite 4, each with a base-stat range for that point in the game.
  - New tiers unlock as you earn badges and beat the Elite Four. You're told the next time you open the Kuray Shop.
- **DemICE's Endgame Challenge:** after the Elite Four, talk to Dem in the League lobby to turn on the challenge.
  - The Elite Four, Blue, the Fighting Arena leaders, Gold and Cynthia use level 100 fusion teams scaled to your strongest Pokémon.
  - Challenge rules: singles only, no items in trainer battles, Set style, and foes have doubled PP.
  - Beating Blue earns emblems; the Silver Emblem opens the Mt. Silver vortex to Cynthia.
- **Triple fusion starters:** PIF's Custom starter menu (new game, when a save file already exists: *Use regular starters? No > Custom*) has a third choice, **Triple fusion**, next to Not fused and Fused. It lists PIF's 26 triple fusions (the legendary trios, the starter trios, Regitrio...). Debug mode also gets *Pokémon > Add triple fusion*. (Pokémon & Fusion module.)
- **Mystery Gift:** KIF's gift "Fire Misbok!" appears in "Search for public gifts". It's a shiny Ghost/Fire Misdreavus/Arbok fusion: it shows that a Pokémon's types aren't always locked to its species.
- **Speed keys:** with speed-up in Toggle mode, L goes to the next speed and R goes back to 1x.
- **Skip the intro:** put an empty file named `NoIntro.krs` in your save folder to go straight to the load screen.
- **Load screen:** links to the KIF Discord and documentation.
- **Mods folder:** the `Mods` folder next to InfiniteFusion.exe takes a mod as a `.rb` file, a folder (its `.rb` files load in name order, or in the order its `mod.json` lists; mods it depends on load first) or a `.zip` (unpacked into a folder of the same name the next time the game starts; the zip is moved to `Mods/Imported`). Folders with a `mod.json` are left to Mod Manager when it's installed. A folder with only pictures and sounds (`Graphics/`, `Audio/`) is a mod too. A mod's pictures and sounds stay in its own folder and the game uses them from there (a mod that loads later wins when two have the same file), so deleting a mod's folder removes it completely. The **Mods** section of Options starts with a row that switches between five lists (Left / Right):
  - **Installed** - every mod with **On / Off** (applies at the next start, shown as *ON/OFF NEXT START*; Mod Manager's mods use Mod Manager's own switch), a settings page for each mod that added settings, and *Settings by category*. A broken mod is skipped instead of crashing the game and shows *ERROR*. **USE** on a mod > **Read description** shows its README (or its short description), and **Uninstall** removes it (asks first); its settings are set aside, outside your save, and come back if you install it again.
  - **Browse** - the mod catalogs (KIF-Mods is the one Mod Manager 2.0 lists). Enter on a mod > **Read description** shows its README, read from the catalog (or its short description if it has none); **Install** installs it, and any mods it needs (it asks first and shows the download size), into `Mods/<mod>`. It starts working the next time the game starts.
  - **Modpacks** - sets of mods the catalogs offer. Enter installs the ones you don't have (and updates any older than the pack wants).
  - **Share Code** - *Copy my share code* copies a code (KIF-...) for the mods you have On; *Use a share code* installs the mods from a code someone copied for you (or type it in). Codes from Mod Manager 2.0 work too.
  - **Updates** - installed catalog mods with a newer version; **Update all** updates them in one go. Only changed files are downloaded, and a mod's own settings are kept. At start-up, right after KIF's own update check, KIF asks "Updates for N mods. Open Mods > Updates?" (not when Updates is Off or there's no internet).
  - **Publish a mod** (PC only) - for modders: pick a folder in `Mods` (or `ModDev` next to the game), fill in name, version (*Raise version* for an update), author, description and tags (saved to its mod.json), and the community catalog's own checks run in game; nothing is sent until they pass. Then `Tools/publish_mod` opens in its own window and sends it with the GitHub CLI under your own GitHub account (straight in for a mod's owners among the catalog's contributors, otherwise as a pull request that is reviewed; the window says which one applies and why). KIF never sees or keeps your GitHub sign-in.
  With Mod Manager 2.0 installed, Browse, Modpacks, Share Code and Updates are left to its own browser.
- **Mods that change KIF:** a mod can replace one KIF feature with its own version, or set some settings and modules while it's On. Those rows show LOCKED ("Set by <mod>"). Switch the mod Off and your own settings are back.
- **Mods that can't start:** a mod made for another KIF version, or one that doesn't work with a mod you have On, isn't loaded. Options > Mods shows it as BLOCKED with the reason. Browse warns before installing one (WON'T START / CLASH).
- **More mod catalogs:** Browse lists KIF-Mods, KIF Mods (cody-png) (KIF's own mods) and Discord Mods (mods shared on Discord), and can list other modders' catalogs too. A mod can bring its own, or add `owner/repo` lines to `KIF_mods_catalogs.txt` next to the game.
- **Misty:** losing to her no longer keeps her gym music playing in the Pokémon Center.
- **Comatose** works for every Pokémon that has it (random abilities, mods), not only Komala (PIF checked for Komala).
- **Celadon Dept. Store:** the X-item clerk sells X Sp. Def (PIF listed a placeholder "Thing" for $50 there by mistake).
- **Trade bubbles:** every NPC who offers a trade shows the trade bubble above their head until the trade is done (PIF only showed it for some of them).
- **Faster PC boxes:** a fusion's icon is made much faster the first time it's shown, and switching boxes no longer draws the new box's icons twice, so flipping between full boxes doesn't stutter. Shiny fusion icons show the shiny colours on the right half in both the party and the PC.
- **Crash log:** if the game crashes, the full error is saved to `KIF_errorlog.txt` in the `Logs` folder next to InfiniteFusion.exe, ready to share. Every other KIF log (session log, frame log, Entrances returns) is in that folder too.
- **Old KIF saves** load directly. Their settings, Pokémon and items carry over.
- **Items from a removed mod:** when a save holds items from a mod that is Off or uninstalled (in the Bag, the PC or held by Pokémon), they are put aside when the save loads instead of showing as UNKNOWN. Turn the mod back on and they return to your Bag.
