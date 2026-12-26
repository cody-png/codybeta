#===============================================================================
# Glossary – help pages: services, rules and how things work, each checked against
# the code or the maps; :at is [map, event, what that event's script has], and kit test 471
# fails when an update moves or changes one.
#   :price / :needs are read while the game runs: a price from the Kuray Shop,
#   a KIF module (or a block) that has to be on. :item (or what :at sells or
#   gives) can be randomized: the row says so instead. :if hides a row. A row with
#   :setting opens it, and shows its description unless it has a :text.
#===============================================================================
module KIF
  module Glossary
    SERVICES = [
      { :id => :sprites, :name => "Missing sprites", :words => ["?", "question mark", "missing sprite", "no sprite", "invisible", "invisible pokemon", "blank sprite", "sprite pack", "sprites missing"], :rows => [
        { :head => "The ? picture", :text => "The game has no picture file for that Pokémon or fusion." },
        { :head => "Invisible sprite", :text => "Its sprite sheet has an empty spot there. Pick another sprite for it, or install the newest sprite pack." },
        { :head => "Sprite packs", :text => "Put the pack, folder or .zip, in Import Sprites next to the game, then restart.", :needs => %w[C-SYS-04_SpriteImport] },
        { :head => "Download data", :text => "On: missing custom sprites are downloaded while you play. Auto-made ones only come in a pack.", :setting => "Download data" },
        { :head => "Which are missing", :text => "Logs/KIF_log.txt lists the Pokémon that showed as a ?." }] },
      { :id => :pick_sprite, :name => "Choosing a sprite", :words => ["sprite", "change sprite", "choose sprite", "wrong sprite", "pick sprite", "reroll sprite", "alt sprite", "individual custom sprites", "custom sprite", "custom sprites", "sprite select"], :rows => [
        { :head => "One Pokémon", :text => "Summary: press {USE}, View Pokédex, go to the sprites, pick one and say Yes." },
        { :head => "Random Sprites", :text => "Off: a species has one sprite, and a new pick changes all of them. On: the Pokédex only blocks or allows sprites.", :setting => "Random Sprites" },
        { :head => "Sprite Select", :text => "On: the game asks for a sprite for each new Pokémon or fusion.", :setting => "Dex Sprite Select" }] },
      { :id => :shiny_odds, :name => "Shiny odds", :words => ["shiny", "shiny rate", "shiny chance", "shiny chances", "shiny odds", "masuda", "masuda method"], :rows => [
        { :head => "Wild Odds", :text => "Out of 65536. 16 is 1 in 4096. Only Pokémon met after a change use the new odds.", :setting => "Wild Shiny Odds" },
        { :head => "Shiny Charm", :text => "2 more tries on wild Pokémon and Eggs, about 3 times the odds. A second Charm adds nothing." },
        { :head => "Getting the Charm", :text => "Beat Gold on Mt. Silver, then talk to your mom at home.", :at => [43, 3, "SHINYCHARM"] },
        { :head => "Masuda method", :text => "5 more tries on an Egg if its parents' trainers had their PCs in different languages. Traded Pokémon count." },
        { :head => "K-Eggs", :text => "10 times the wild odds. Sparkling K-Eggs: 40 times.", :needs => %w[F-ITEM-02_KurayEggs] },
        { :head => "Gamble Odds", :text => "PC or party > Kuray Actions makes a Pokémon shiny for $1,000 a try, at these odds.", :setting => "Shiny Gamble Odds" }] },
      { :id => :shiny_color, :name => "Shiny colours", :words => ["shiny color", "shiny colors", "shiny colour", "reroll shiny", "reroll color", "gamble", "restore shiny", "shiny dye", "shiny fuse", "shiny breed", "shiny fusion"], :rows => [
        { :head => "New colour", :text => "PC or party > Kuray Actions, on a shiny Pokémon. $1,000 a try, and it can miss.", :needs => %w[F-SHINY-02_ShinyEconomy] },
        { :head => "Old colour", :text => "A new colour replaces the old one for good.", :needs => %w[F-SHINY-02_ShinyEconomy] },
        { :head => "Colours", :text => "How far shiny colours can change: Simple, Normal, or Advanced for the widest range.", :setting => "Shiny Colors" },
        { :head => "Fusing", :text => "A fusion is shiny if either part is. Unfused, only the part that was shiny is." },
        { :head => "Fuse Dye", :text => "Off: the body's colours, or the head's if both are shiny. On: the head's. Random: new ones.", :setting => "Shiny Fuse Dye" },
        { :head => "Breeding", :text => "Eggs don't inherit it." }] },
      { :id => :icons, :name => "Icons", :words => ["icon", "icons", "pizza", "star", "stars", "shiny star", "shiny stars", "star colour", "star color", "box letters", "sort lock", "export lock", "padlock", "pkrs", "pokerus"], :rows => [
        { :head => "Star", :text => "Shiny. Two stars: both halves of the fusion are." },
        { :head => "Star colours", :text => "Colours on Normal: red is usual, yellow has mixed colours, black is inverted, cyan is both.", :needs => %w[F-SHINY-01_ShinyEngine] },
        { :head => "Pizza", :text => "A joke for 1 in 256 Pokémon. The real gender still counts for breeding.", :needs => %w[F-POKE-03_Gender] },
        { :head => "Green gender sign", :text => "The Pokémon has no gender.", :needs => %w[F-POKE-03_Gender] },
        { :head => "S and E in the PC", :text => "Sort lock and export lock of that box. Red is locked, green is open.", :needs => %w[F-PC-01_PCExtras] },
        { :head => "Padlock", :text => "Evolution Lock: that Pokémon won't evolve.", :needs => %w[F-POKE-01_EvolutionLock] },
        { :head => "PKRS", :text => "Pokérus. A small mark in the Summary means it had it before." }] },
      { :id => :nature, :name => "Natures", :words => ["nature", "natures", "change nature", "mint", "mints", "psychiatrist"] , :rows => [
        { :head => "Pokémon Psychiatrist", :text => "Cinnabar Island, in a house. $3,000 for a random nature.", :at => [207, 1, "poke.setNature(rand("] },
        { :head => "Mint", :text => "Pause menu > Kuray Shop, {price}. Pick any nature.", :price => :MINT, :needs => %w[F-ITEM-01_KurayShop F-POKE-02_ItemEffects] },
        { :head => "Fusing", :text => "The fusion keeps one of its two parts' natures. You pick which." }] },
      { :id => :ability, :name => "Changing abilities", :words => ["change ability", "change abilities", "changing ability", "ability change", "ability", "hidden ability", "hidden abilities", "get hidden ability"], :rows => [
        { :head => "Ability Capsule", :text => "Sold in a house in Crimson City. Switches to another normal ability.", :at => [168, 4, "pbPokemonMart([:ABILITYCAPSULE"] },
        { :head => "Secret Capsule", :text => "Sprout Tower. Take the ball on the left first, or this one is a Wailmer Pail. Also offers hidden abilities.", :at => [539, 11, "pbItemBall(PBItems::SECRETCAPSULE"] },
        { :head => "Fusing", :text => "Pick the fusion's ability from the ones its two parts have." },
        { :head => "Wild ones", :text => "In Hidden Forest and Deep Sea, wild Pokémon can have a hidden ability." },
        { :head => "One more area", :text => "One area at a time, a new one every 1,500 steps. The Dream Mirror (Boon Island, 10 Heart Scales) names it if you've been there.", :at => [624, 3, "DREAMMIRROR"] }] },
      { :id => :fusion_abilities, :name => "Fusion abilities", :words => ["fusion abilities", "fusion ability", "fused ability", "two abilities", "both abilities", "double ability", "double abilities", "innates"], :rows => [
        { :head => "Your fusions", :text => "One ability, picked from the ones the two parts have.", :if => proc { !many_abilities? } },
        { :head => "Both abilities", :text => "Not in KIF itself. The Elite Redux mod gives each Pokémon several.", :if => proc { !many_abilities? } },
        { :head => "Elite Redux", :text => "Pick 1 ability and 3 innates from both parts.", :if => proc { many_abilities? } },
        { :head => "Wild fusions", :text => "The first ability of the head or of the body." },
        { :head => "Capsules", :text => "Ability Capsule and Secret Capsule offer abilities of both parts.", :needs => %w[F-POKE-02_ItemEffects] }] },
      { :id => :ivs, :name => "IVs", :words => ["iv", "ivs", "individual values", "check ivs"], :rows => [
        { :head => "IV check", :text => "Saffron City, machines in a house. $1,000 each time.", :at => [196, 4, "poke.iv[:HP]"] },
        { :head => "Max IVs", :setting => "Max IVs Mode" },
        { :head => "Summary IVs/EVs", :setting => "Summary IVs/EVs" }] },
      { :id => :evs, :name => "EVs", :words => ["ev", "evs", "effort values", "reset evs", "lower evs"], :rows => [
        { :head => "EV-lowering berries", :text => "Kin Island, in a house. $750 each.", :at => [626, 7, "pbPokemonMart([:POMEGBERRY"] },
        { :head => "EV Allocation", :text => "On: EVs from battles become points you spend yourself, on the Summary's Skills page.", :setting => "EV Allocation" },
        { :head => "EV Training", :setting => "EVs Train Mode" },
        { :head => "No EVs", :setting => "No-EVs Mode" }] },
      { :id => :fusing, :name => "Fusing", :words => ["fuse", "fusing", "splicers", "fuse ivs", "fuse evs", "fusion level", "reverse dna", "reverse fusion", "reverse", "reverser", "swap head and body"], :rows => [
        { :head => "DNA Splicers", :text => "Sold in Poké Marts. Use from the Bag, or Fuse in the PC.", :item => [:DNASPLICERS, "shop"] },
        { :head => "Level", :text => "Twice the higher level plus the lower one, divided by 3. Super Splicers keep the higher level." },
        { :head => "IVs", :text => "The average of the two. Super Splicers take the higher one." },
        { :head => "EVs", :text => "The body's." },
        { :head => "Nature and ability", :text => "Pick from the two parts'." },
        { :head => "Moves", :text => "Pick 4 from both parts' moves and the fusion's own.", :needs => %w[F-FUSION-04_FusionBuilder] },
        { :head => "Held items", :text => "Both go to your Bag." },
        { :head => "DNA Reverser", :text => "Swaps head and body. Silph Co. sells it after Giovanni leaves.", :at => [121, 16, "setPrice(:DNAREVERSER"] }] },
      { :id => :unfusing, :name => "Unfusing", :words => ["unfuse", "unfusing", "unfused", "split fusion", "keep ivs", "unfuse ivs"], :rows => [
        { :head => "How", :text => "Party or PC: pick the fusion, then Unfuse. Uses up one DNA or Super Splicers. Infinite Splicers stay." },
        { :head => "You get back", :text => "Each part with its own IVs, nature, ability and nickname from before." },
        { :head => "EXP", :text => "Each part gets all EXP the fusion won in battle. Rare Candy levels are lost." },
        { :head => "EVs", :text => "EVs earned while fused are lost." },
        { :head => "Evolutions", :text => "Parts that evolved while fused stay evolved." },
        { :head => "Caught fusions", :text => "Both parts come out at 3/4 of its level." },
        { :head => "Unfuse Traded", :text => "On: traded fusions can be unfused. Off: they can't.", :setting => "Unfuse Traded" }] },
      { :id => :fusion_types, :name => "Fusion types", :words => ["fusion types", "fusion type", "fused type", "dominant type", "dominant types", "change fusion type", "same type twice"], :rows => [
        { :head => "Your fusions", :text => "While fusing, pick both types from the two parts'.", :needs => %w[F-FUSION-04_FusionBuilder] },
        { :head => "Change them later", :text => "Summary: press {USE}, then Types. Free.", :needs => %w[F-FUSION-04_FusionBuilder] },
        { :head => "Same type twice", :text => "Only if both parts have it. Weaknesses and resistances count twice, and its moves get x2.", :needs => %w[F-FUSION-04_FusionBuilder] },
        { :head => "Other fusions", :text => "The head's first type and the body's second, or the body's only one." },
        { :head => "Dominant Types", :text => "On: some Pokémon always pass on the same type. A Bulbasaur body gives Grass.", :setting => "Dominant Fusion Types" },
        { :head => "One fusion", :text => "Search two Pokémon together to see both fusions." }] },
      { :id => :fusion_stats, :name => "Fusion stats", :words => ["fusion stats", "fusion stat", "stat split", "head or body", "dex number", "pokedex number", "fusion number", "self fusion", "self fusion boost", "self fuse"], :rows => [
        { :head => "From the head", :text => "HP, Sp. Atk and Sp. Def: 2/3 the head's, 1/3 the body's.", :if => proc { pif_fusion_stats? } },
        { :head => "From the body", :text => "Attack, Defense and Speed: 2/3 the body's, 1/3 the head's.", :if => proc { pif_fusion_stats? } },
        { :head => "Base Stats", :text => "Head or Better: sliders in Settings set how much of each stat comes from the head, or from the higher part.", :setting => "Fusion BaseStats" },
        { :head => "Self-Fusion Boost", :text => "On: a Pokémon fused with itself gets a stat boost, bigger for weak ones.", :setting => "Self-Fusion Stat Boost" },
        { :head => "Boost by total", :text => "Under 100 x2.8, 100s x1.81, 200s x1.47, 300s x1.19, 400s x1.13, 500s x1.09, 600s x1.06, 700s x1.04.", :needs => %w[F-FUSION-01_FusionRules] },
        { :head => "Fusion number", :text => "The body's Pokédex number x 576, plus the head's." }] },
      { :id => :evolving, :name => "Evolving", :words => ["evolve", "evolution", "fusion evolve", "not evolving", "trade evolution", "trade evolutions", "trade evo", "evolution lock", "evolve fusion", "link cable"], :rows => [
        { :head => "Fusions", :text => "Either half can evolve, at the fusion's level. Use stones on the fusion." },
        { :head => "Won't evolve?", :text => "An Everstone stops it." },
        { :head => "Enable EvoLock", :text => "On: PC > Kuray Actions > Lock Evolution stops a Pokémon from evolving.", :setting => "Enable EvoLock" },
        { :head => "Cancelled it?", :text => "Party: pick the Pokémon, then Evolve!" },
        { :head => "Trade evolutions", :text => "No trade needed: a level, or an item such as the Linking Cord. Each Pokémon's page says which." },
        { :head => "Linking Cord", :text => "Battle Factory, Prize Exchange. 10 Battle Tokens.", :at => [786, 4, "setPrice(:LINKINGCORD,10)"] },
        { :head => "Linking Cord", :text => "Hotel quest reward: 3 after 15 quests.", :item => [:LINKINGCORD, "given"] },
        { :head => "Linking Cord", :text => "Goldenrod Radio Tower. 20,000 Radio Points, won in its quiz.", :at => [247, 5, "setPrice(:LINKINGCORD,20000)"] }] },
      { :id => :triple, :name => "Triple fusions", :words => ["triple", "triple fusion", "triple fusions", "colress", "3 fusion", "zapmolcuno"], :rows => [
        { :head => "The machine", :text => "Colress, Mt. Moon B2F. Bring all three, unfused. You get an Egg and keep them.", :at => [105, 43, "pbCallBub"] },
        { :head => "Before that", :text => "Touch the icy rock at Lake of Rage with the Light Stone, face Kyurem, then talk to Colress.", :at => [645, 6, "pbCallBub"] },
        { :head => "Legendary trios", :text => "Kanto birds, Johto beasts, Regis, Hoenn's, Sinnoh's and Unova's box trios." },
        { :head => "Starter trios", :text => "Final stages of generations 1 to 4 and 6." },
        { :head => "Other trios", :text => "Mew Celebi Jirachi, Mewtwo Deoxys Genesect, Solrock Lunatone Minior, Stunfisk Bruxish Luvdisc." },
        { :head => "Limits", :text => "Each trio once. They can't be unfused." }] },
      { :id => :relearn, :name => "Move Relearner", :words => ["relearn", "relearner", "remember moves", "move teacher", "move reminder", "old moves", "move tutor", "change moves"], :rows => [
        { :head => "Change moves", :text => "Party menu. Free. Level-up moves and moves it knew before.", :needs => %w[F-POKE-04_MoveLearning] },
        { :head => "Change moves", :text => "Party menu. Free. Moves it knew before.", :if => proc { !KIF::Modules.active?("F-POKE-04_MoveLearning") } },
        { :head => "Egg Moves", :text => "On: Change moves lists Egg moves too.", :setting => "Egg Moves" },
        { :head => "Event Moves", :text => "On: Change moves and the Egg Move Teacher have event moves too.", :setting => "Event Moves" },
        { :head => "Tutor.net", :text => "On: in the pause menu. Your TMs are free. A visited tutor's move costs $10,000 once.", :setting => "Tutor.net" },
        { :head => "Trade Center", :text => "Through a door in most Pokémon Centers. $1,000 a move.", :at => [129, 12, "can_relearn_move?"] },
        { :head => "Pokémon League", :text => "Indigo Plateau. $2,000 a move.", :at => [314, 12, "can_relearn_move?"] },
        { :head => "Rare moves", :text => "Knot Island, in a house. Moves it can't normally learn. The first is free, then 2 Heart Scales each.", :at => [765, 7, "pbSpecialTutor"] }] },
      { :id => :eggmoves, :name => "Egg moves", :words => ["egg move", "egg moves", "egg move teacher", "egg move tutor"], :rows => [
        { :head => "Egg Move Teacher", :text => "Battle Factory, Prize Exchange. 3 Battle Tokens a move.", :at => [786, 1, "has_egg_move?"] },
        { :head => "Egg Moves", :setting => "Egg Moves" }] },
      { :id => :deleter, :name => "Move Deleter", :words => ["forget move", "forget moves", "delete move", "delete moves", "forget a move"], :rows => [
        { :head => "Move Deleter", :text => "Vermillion City, in a house. Free.", :at => [37, 6, "forget_move_at_index"] }] },
      { :id => :nickname, :name => "Nicknames", :words => ["nickname", "rename", "rename pokemon", "name rater"], :rows => [
        { :head => "Party menu", :text => "Pick the Pokémon, then Nickname. The PC has it too." },
        { :head => "Name Rater", :text => "Lavender Town, Nicknaming Club. Rates nicknames.", :at => [421, 1, "PBSpecies.getName"] }] },
      { :id => :daycare, :name => "Breeding", :words => ["daycare", "day care", "breed", "breeding", "egg", "eggs", "breed fusion", "breed legendary", "egg iv", "egg nature", "inherit"], :rows => [
        { :head => "Day Care", :text => "Route 5. Leave two Pokémon; the man outside has the Egg.", :at => [13, 2, "pbDayCareDeposit"] },
        { :head => "Pairs", :text => "Male and female that share an egg group, or one and a Ditto. Not baby Pokémon." },
        { :head => "Legendaries", :text => "Only with Legendary Breeding On. It shows in Options once Head Legendary Breeding is On.", :needs => %w[C-FUSION-01_LegendaryBreeding F-FUSION-02_Breeding] },
        { :head => "Fusions", :text => "They have both parts' egg groups. With a Ditto: either part, or a new fusion of the two." },
        { :head => "Fusion Egg Odds", :text => "Custom: you choose the chance that an Egg is a fusion.", :setting => "Fusion Egg Odds" },
        { :head => "Head Legendary Breeding", :setting => "Head Legendary Breeding" },
        { :head => "Legendary Breeding", :setting => "Legendary Breeding" },
        { :head => "IVs", :text => "3 come from the parents, 5 if one holds a Destiny Knot." },
        { :head => "Nature", :text => "A parent holding an Everstone passes it on." }] },
      { :id => :fossils, :name => "Fossils", :words => ["fossil", "revive fossil", "old amber lab"], :rows => [
        { :head => "Cinnabar Lab", :text => "Cinnabar Island. Every fossil, Old Amber too. Free.", :at => [209, 1, "pbConvertItemToPokemon"] },
        { :head => "Pewter City Museum", :text => "Beat Lt. Surge, the 3rd Gym, first. Every fossil but Old Amber. Takes 4 hours on the game's clock.", :at => [381, 1, "pbConvertItemToPokemon"] }] },
      { :id => :hiddenpower, :name => "Hidden Power type", :words => ["hidden power type", "change hidden power"], :rows => [
        { :head => "Hidden Chamber", :text => "Ruins of Alph. Teaches Hidden Power of the room's type.", :at => [677, 1, "poke.hiddenPower = pbGet(219)"] }] },
      { :id => :happiness, :name => "Friendship", :words => ["happiness", "friendship check"], :rows => [
        { :head => "Friendship check", :text => "Cerulean City, in a house. Reads your first Pokémon.", :at => [389, 3, "h=poke.happiness"] }] },
      { :id => :heal, :name => "Healing anywhere", :words => ["heal button", "heal menu", "heal party", "heal anywhere", "pc anywhere"], :rows => [
        { :head => "Kuray QoL", :text => "On: Heal Pokémon and PC are in the pause menu. Free.", :setting => "Kuray QoL" },
        { :head => "Not everywhere", :text => "Not in Victory Road, at the Elite Four or on Mt. Silver.", :needs => %w[F-UI-01_QoLPauseMenu] }] },
      { :id => :safari, :name => "Safari Zone", :words => ["safari", "safari steps", "safari balls"], :rows => [
        { :head => "Each visit", :text => "Fuchsia City. $500 for 600 steps and 30 Safari Balls. No setting changes that.", :at => [473, 4, "pbSafariState.pbStart(30)"] }] },
      { :id => :battle_items, :name => "Used and stolen items", :words => ["used berries", "lost berries", "consumables", "steal items", "stolen items", "thief items"], :rows => [
        { :head => "Recover Consumables", :setting => "Recover Consumables" },
        { :head => "Items to Bag", :text => "On: with an item held, what Thief or Covet takes from wild Pokémon goes to the Bag. Pickup finds go there too.", :setting => "Items to Bag" }] },
      { :id => :ability_facts, :name => "Sturdy and Synchronize", :words => ["synchronize nature", "one hit ko"], :rows => [
        { :head => "Sturdy", :text => "At full HP, a hit that would knock it out leaves 1 HP. One-hit KO moves fail." },
        { :head => "Synchronize", :text => "First in your party: wild Pokémon have a 50% chance to get its nature." }] },
      { :id => :gender, :name => "Changing gender", :words => ["gender", "change gender"], :rows => [
        { :head => "Gender Stone", :text => "Pause menu > Kuray Shop, {price}.", :price => :TRANSGENDERSTONE, :needs => %w[F-ITEM-01_KurayShop] }] },
      { :id => :kurayshop, :name => "Kuray Shop", :words => ["kurayshop", "k egg", "k eggs", "kuray egg", "kuray eggs"], :rows => [
        { :head => "Where", :text => "Pause menu, with Kuray QoL On.", :needs => %w[F-ITEM-01_KurayShop] },
        { :head => "K-Eggs", :text => "Sold there too, stronger ones with more badges. Using one gives a Pokémon, or an Egg with K-Eggs > Usage on Egg.", :needs => %w[F-ITEM-01_KurayShop F-ITEM-02_KurayEggs] }] },
      { :id => :heldshop, :name => "Held Items shop", :words => ["held items", "held item", "held item shop", "second shop"], :rows => [
        { :head => "Where", :text => "Pause menu > Held Items, with Kuray QoL On.", :needs => %w[F-ITEM-05_HeldItems] }] },
      { :id => :mega, :name => "Mega Evolution", :words => ["mega", "mega evolve", "mega evolution", "mega stone", "mega stones", "mega ring", "mega fusion"], :rows => [
        { :head => "Mega Evolution", :text => "Not in KIF itself. The Megas mod adds it.", :if => proc { !defined?(::Megas) } },
        { :head => "Stones", :text => "Saffron City, Poké Mart, after Silph Co. $10,000 each. More with 7 and 8 badges and after the League.", :if => proc { defined?(::Megas) } },
        { :head => "In battle", :text => "Hold the stone, press {ACTION} in the Fight menu, then pick a move. No Mega Ring needed.", :if => proc { defined?(::Megas) } },
        { :head => "Fusions", :text => "A stone works on its half. For both, hold one stone and have the other in the Bag.", :if => proc { defined?(::Megas) } }] },
      { :id => :controls, :name => "Controls", :words => ["controls", "keys", "keybinds", "key binds", "buttons", "rebind", "speed up", "fast forward", "speed", "full screen", "fullscreen", "shortcuts"], :rows => [
        { :head => "Speed-up: Type", :text => "Hold: fast while {X} is held. Toggle: each press of {X} goes one step faster, then back to 1x.", :setting => "Speed-up type" },
        { :head => "Speed-up: Overworld", :setting => "Speed-up (Overworld)" },
        { :head => "Speed-up: Battles", :setting => "Speed-up (Battles)" },
        { :head => "Change keys", :text => "Press F1." },
        { :head => "Screen Size", :text => "Full is full screen.", :setting => "Screen Size" },
        { :head => "Quicksave", :setting => "Quicksave" },
        { :head => "Restart", :text => "F12. What isn't saved is lost." }] },
      { :id => :stab, :name => "Same-type bonus (STAB)", :words => ["stab", "stabs", "same type bonus", "same type attack bonus", "double stab"], :rows => [
        { :head => "What it is", :text => "A move does x1.5 damage when its user has the move's type." },
        { :head => "Adaptability", :text => "Adds 0.5, so x1.5 becomes x2." },
        { :head => "One type twice", :text => "A fusion given the same type twice gets x2 for it, or x2.5 with Adaptability.", :needs => %w[F-FUSION-04_FusionBuilder] },
        { :head => "From abilities", :text => "Elite Redux: each ability that gives a bonus adds 0.5, and so does each Adaptability. Some only help a Pokémon that doesn't have the type.", :if => proc { KIF::Glossary.many_abilities? } },
        { :head => "Trying it out", :text => "Search an ability and a type together, like \"Moon Spirit Fairy\".", :if => proc { KIF::Glossary.many_abilities? } }] },
      { :id => :training, :name => "Training Blissey", :words => ["training blissey", "training dummy", "test damage", "damage test", "dummy", "practice battle", "test build"], :rows => [
        { :head => "Where", :text => "In every Pokémon Center, on the right.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "What it does", :text => "After each move you see its damage and how it compares with the last one. It never faints, and its HP come back every turn.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Setting it up", :text => "Pick its types, ability, item, stats, HP, status and a move it uses each turn, and the weather and terrain. Run opens this menu during the battle.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Super effective hits", :text => "Give it the type you want to hit. Without one, every hit is neutral.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Snatch, Sucker Punch, Counter", :text => "Give it a move to react to, like Swords Dance or Tackle.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Skill Swap, Trace, Trick", :text => "Give it an ability or an item to take.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Luck", :text => "At first, damage has no random part and only sure crits happen. Both can be changed. Moves never miss.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Your team", :text => "Healed copies fight, so nothing is used up and no EXP is earned. PP don't run out. Start over heals them and gives their items back.", :needs => %w[C-BATTLE-07_TrainingBlissey] }] },
      { :id => :damage, :name => "Seeing damage", :words => ["damage", "damage values", "damage numbers", "see damage"], :rows => [
        { :head => "Training Blissey", :text => "In every Pokémon Center. It shows the damage of each move.", :needs => %w[C-BATTLE-07_TrainingBlissey] },
        { :head => "Battle Info", :text => "On: press {ACTION} in battle for stats, effects and a log of the battle.", :setting => "Battle Info" },
        { :head => "Move Effectiveness", :setting => "Move Effectiveness" }] },
      { :id => :difficulty, :name => "Difficulty and modes", :words => ["difficulty", "game mode", "game modes", "easy mode", "hard mode", "remix", "remix mode", "classic", "classic mode", "expert", "expert mode", "base stats mode", "no levels mode", "single species", "single species mode", "ai", "trainer ai", "smart ai"], :rows => [
        { :head => "Easy", :text => "The whole team gets EXP, and poison doesn't hurt while walking.", :setting => "Difficulty" },
        { :head => "Hard", :text => "Trainers are 10% higher in level, and their next Pokémon isn't named.", :setting => "Difficulty" },
        { :head => "Battle AI", :text => "Trainers play at full skill on any Difficulty with DemICE's AI. PIF's plays smarter on Hard.", :setting => "Battle AI" },
        { :head => "Remix", :text => "Other teams for all trainers and other wild Pokémon." },
        { :head => "Expert", :text => "Harder trainer teams. Help Man > Advanced options > Experimental options > Other experimental options. Marks the save as randomized." },
        { :head => "Single Species mode", :text => "One half of every trainer's fusions becomes a species you pick. Help Man > Advanced options > Experimental options." },
        { :head => "Base Stats Mode", :text => "The No levels mode in that same menu, so it marks the save too. Stats follow your badges, not levels." }] },
      { :id => :levelcap, :name => "Cap for each badge", :words => ["cap for each badge", "level caps", "level limit", "caps", "gym level"], :rows => [
        { :head => "Level Cap", :text => "Easy is 110% of the cap below, Normal 100%, Hard 90%.", :setting => "Level Cap" },
        { :head => "Cap Behavior", :text => "Smart saves EXP past the cap until it rises. Lock gives none. RC turns each level into a Rare Candy.", :setting => "Cap Behavior" },
        { :head => "0 to 8 badges", :text => "12, 22, 26, 35, 38, 45, 51, 54, 62.", :needs => %w[F-BATTLE-08_LevelCaps] },
        { :head => "9 to 15 badges", :text => "62, 63, 64, 64, 65, 67, 68. No cap at 16.", :needs => %w[F-BATTLE-08_LevelCaps] },
        { :head => "Hard difficulty", :text => "All caps are 10% higher.", :needs => %w[F-BATTLE-08_LevelCaps] }] },
      { :id => :nuzlocke, :name => "Nuzlocke and monotype", :words => ["nuzlocke", "nuzlocke mode", "monotype", "mono type", "mono", "challenge run", "permadeath"], :rows => [
        { :head => "Nuzlocke", :text => "A new save asks. The rules can't change once it starts.", :setting => "Nuzlocke" },
        { :head => "Rules", :text => "Catch only the first wild Pokémon of each area. A fainted fusion loses both parts.", :needs => %w[F-BATTLE-05_ChallengeModifiers] },
        { :head => "Dupes clause", :text => "Lines you have, parts of fusions too, don't use up an area.", :setting => "Dupes clause" },
        { :head => "Monotype", :text => "Randomized saves: Randomizer > Pokémon page > Monotype. Trainers keep any type.", :needs => %w[C-RAND-01_Randomizer] }] },
      { :id => :randomizer, :name => "Randomizer", :words => ["randomizer", "randomise", "randomize", "bst range", "shuffle", "no wild pokemon", "empty grass", "randomized trainers", "wrong wild pokemon", "randomizer co-op", "same seed", "seed", "share randomizer"], :rows => [
        { :head => "Start", :text => "Pick Randomized mode on a new save." },
        { :head => "Randomizer", :text => "Change it on a randomized save. A Pokémon Center's Help Man opens it too.", :setting => "Randomizer" },
        { :head => "Shuffle again", :text => "Change the Seed, then Randomize now. Your party and boxes stay.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Wild encounters", :text => "Swap: a species is always the same other one. Route: each route on its own.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Dynamic, Dynamic Route", :text => "Dynamic: a new species in every encounter. Dynamic Route: new ones each time you enter a route.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Strength range", :text => "How close in total stats the replacement is. 999 is any.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Gifts, trades", :text => "Randomizer > Pokémon: Gift Pokémon, Trades, Starters and Static encounters each have a switch.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Trainers", :text => "Randomizer > Trainers. Random, or Follow wild to use the same swaps as wild Pokémon.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Abilities, types, moves", :text => "Randomizer > Pokémon data.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "Same as a friend", :text => "Presets & sharing: copy the settings code. The friend pastes it, then Randomize now.", :needs => %w[C-RAND-01_Randomizer] },
        { :head => "No wild Pokémon?", :text => "A Repel or an active Poké Radar keeps them away." }] },
      { :id => :radar, :name => "Radar chaining", :words => ["chain", "chaining", "radar chain", "poke radar", "poke radar chain", "shaking grass"], :rows => [
        { :head => "Getting it", :text => "Fuse 5 times, see the aide in Cerulean's Pokémon Center, then show him an Abra on Route 24.", :at => [8, 19, "POKERADAR"] },
        { :head => "Chain", :text => "Step into a shaking patch, then win or catch. The same species adds to the chain." },
        { :head => "Best patch", :text => "The farthest one keeps the chain most often." },
        { :head => "What ends it", :text => "Fleeing, losing, another species, no patch shaking, or leaving the grass." },
        { :head => "Radar+", :text => "On: a bad roll or no shaking patch doesn't end the chain.", :setting => "PokeRadar+" },
        { :head => "Shiny odds", :text => "They keep rising past 40.", :needs => %w[F-ITEM-04_PokeRadarPlus] }] },
      { :id => :story, :name => "Stuck in the story", :words => ["stuck", "story", "where next", "sewer", "sewers", "manhole", "pokemon tower", "rocket line", "team rocket quest", "johto", "badge 9", "badge 12", "badge 13", "whitney", "jasmine", "morty"], :rows => [
        { :head => "Oak's Parcel", :text => "Viridian City, Poké Mart. Take it to Oak's Lab.", :at => [81, 2, "OAKSPARCEL"] },
        { :head => "S.S. Ticket", :text => "Help Bill in the lighthouse on Cerulean Cape.", :at => [11, 4, "SSTICKET"] },
        { :head => "Pokémon Tower", :text => "Wear the Silph Scope from the Rocket Hideout, under Celadon's sewers. It's a hat.", :at => [457, 3, "SILPHSCOPE"] },
        { :head => "Grunt on the manhole", :text => "Use Celadon's other sewer entrance and climb out where he stands." },
        { :head => "Sewers closed?", :text => "Not in the Rocket uniform, and not while the quest's Eevee follows you." },
        { :head => "Team Rocket", :text => "Join after Nugget Bridge, Route 24, before the 8th badge. Then see Petrel in Cerulean City." },
        { :head => "To Johto", :text => "Train from Saffron City to Goldenrod City, $1,000. Its Gym opens after the League." },
        { :head => "Badges 9 to 16", :text => "Goldenrod, Azalea, Violet, Blackthorn, Boon Island, Mahogany, Ecruteak, Olivine." },
        { :head => "Azalea flood", :text => "Beat Eusine there, get Dive from Kurt, then clear the Shellder in Slowpoke Well." },
        { :head => "Ecruteak Gym", :text => "Meet Morty in the Burned Tower first." },
        { :head => "Jasmine", :text => "In Berry Forest, find her nephew and his 5 friends, talk to her, then battle her on Bond Bridge." },
        { :head => "GS Ball", :text => "For 50 quests, from a hotel. Use it at the shrine in Ilex Forest.", :at => [266, 5, "GSBALL"] }] },
      { :id => :hms, :name => "HMs", :words => ["hm", "hms", "hidden machines", "hidden machine", "field moves"], :rows => [
        { :head => "Cut", :text => "S.S. Anne's captain. 1 badge.", :at => [35, 1, "HM01"] },
        { :head => "Flash", :text => "From a hotel after 1 quest. 1 badge. The Lantern, after 10 quests, does the same." },
        { :head => "Rock Smash", :text => "A museum worker in Vermillion City. No badge.", :at => [19, 43, "HM07"] },
        { :head => "Fly", :text => "The house on Route 16. 3 badges.", :at => [439, 1, "HM02"] },
        { :head => "Strength", :text => "Wake Route 12's Snorlax, then Jasmine gives it. 5 badges.", :at => [159, 6, "HM04"] },
        { :head => "Surf", :text => "Safari Zone, Secret House. 6 badges.", :at => [107, 1, "HM03"] },
        { :head => "Dive", :text => "Kurt, in flooded Azalea Town, after Eusine. 9 badges.", :at => [338, 27, "HM06"] },
        { :head => "Waterfall", :text => "Prof. Elm, New Bark Town. 10 badges.", :at => [325, 4, "HM05"] },
        { :head => "Rock Climb", :text => "Mt. Silver. 16 badges.", :at => [778, 1, "HM10"] }] },
      { :id => :multiplayer, :name => "Multiplayer", :words => ["multiplayer", "online", "host", "join", "how many players", "friend", "steam", "lan", "pvp", "co-op", "coop", "squad"], :rows => [
        { :head => "Multiplayer", :text => "On adds Multiplayer to the pause menu. PC only.", :setting => "Multiplayer" },
        { :head => "Host and join", :text => "One picks Host a game and sends the code. The friend picks Join with a code.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Steam or same network", :text => "With Steam running: Host on Steam, then invite. Same network: Find on this network, then type the code.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Players", :text => "2 or 3. Set it before hosting.", :setting => "Players" },
        { :head => "Against each other", :text => "Challenge your friend: single, double or triple. Nothing is won or lost.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Mods and settings", :text => "They can differ. Joining over Steam lists the differences first.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Not shared", :text => "Weather, time and story progress.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Squad, GTS, Platinum", :text => "Not in KIF itself. A mod has them." }] },
      { :id => :coop, :name => "Battling together", :words => ["battle together", "fight together", "battle friend", "battle with a friend", "catch co-op", "giovanni co-op", "rival co-op", "co-op battle", "co-op rules", "volcano", "sync", "sync settings", "settings match", "desync", "weather sync"], :rows => [
        { :head => "Start", :text => "Both pick Fight together and stay on the same map. The friend can't be in a menu or talking.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Battles", :text => "A double with one Pokémon from each team, a triple with three players. Foes come from whoever starts it.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "First rival battle", :text => "Works together too, once both are in Oak's Lab with a Pokémon.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Co-op: bigger trainer teams", :text => "On: trainers bring twice the Pokémon for two players, three times for three. The host's setting counts.", :setting => "Co-op: bigger trainer teams" },
        { :head => "Catching", :text => "You can throw with two wild Pokémon out. You keep what you catch.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Co-op: second ball", :text => "If the first ball catches it, the second goes at the other wild Pokémon or back to the Bag.", :setting => "Co-op: second ball" },
        { :head => "EXP and money", :text => "Each player gets their own.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Badges", :text => "Each player beats the Gym Leader in their own game.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Always solo", :text => "Fights with a story partner, the bosses on Mt. Ember and Mt. Silver, and the Endgame Challenge.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Solo places", :text => "Safari Zone, Bug Contest, Battle Tower and Battle Factory.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Settings", :text => "Shiny odds, difficulty, AI and damage variance are the host's. Level caps and EXP are your own.", :needs => %w[F-NET-01_Multiplayer] }] },
      { :id => :trading, :name => "Trading", :words => ["trade", "trading", "trades", "gts", "auth_required", "trade pokemon"], :rows => [
        { :head => "With a friend", :text => "Save, then Multiplayer > Trade. Each offers one Pokémon and both confirm.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "Not allowed", :text => "Your last able Pokémon, Soul Link or dead Nuzlocke ones, and ones the other game doesn't have.", :needs => %w[F-NET-01_Multiplayer] },
        { :head => "GTS", :text => "Not in KIF itself. A mod has it." },
        { :head => "Wonder Trade", :text => "Its own page: search for Wonder Trade." }] },
      { :id => :wondertrade, :name => "Wonder Trade", :words => ["wondertrade", "wonder trades", "wonder trade ticket"], :rows => [
        { :head => "Trade Center", :text => "Through a door in most Pokémon Centers. Needs 1 badge and a ticket each time.", :at => [129, 15, "pbWonderTrade(1"] },
        { :head => "Tickets", :text => "From Gym Leaders. The Trade Center sells more for $8,000 each." }] },
      { :id => :bosses, :name => "Bosses, Alphas, families", :words => ["boss", "bosses", "alpha", "alphas", "family", "families", "shiny family", "shiny families", "overworld encounters", "platinum", "plat", "new pokemon"], :rows => [
        { :head => "Bosses, Alphas, families", :text => "Not in KIF itself. Mods add them, with their own settings in Options > Mods." },
        { :head => "Platinum", :text => "Not in KIF itself. A mod adds it." },
        { :head => "Pokémon walking around", :text => "Not in Kanto. A mod adds them." }] },
      { :id => :expshare, :name => "Sharing EXP", :words => ["share exp", "exp all", "expall", "sharing exp"], :rows => [
        { :head => "Exp. Share", :text => "Cerulean City Pokémon Center. Fuse 5 times first.", :at => [80, 3, "pbReceiveItem(:EXPSHARE"] },
        { :head => "Exp. All", :text => "Gate between Fuchsia City and Route 15, upstairs. Fuse 20 times first; repeats count.", :at => [213, 5, "pbReceiveItem(:EXPALL"] },
        { :head => "EXP All Sharing", :setting => "ExpAll Redistribution" }] },
      { :id => :clothes, :name => "Clothes and hair", :words => ["clothes", "outfit", "outfits", "hair", "hairstyle", "hair dye", "hat", "hats", "haircut"], :rows => [
        { :head => "Clothes and hats", :text => "Most Poké Marts and the Dept. Stores in Celadon and Goldenrod." },
        { :head => "Hat stall", :text => "Goldenrod Tunnel, every day but Friday.", :at => [240, 7, "hatShop"] },
        { :head => "Hair", :text => "Hotels in towns. Dye is $1,000.", :at => [465, 11, "hairShop"] },
        { :head => "Change", :text => "Pause menu > Outfit." }] },
      { :id => :starters, :name => "Custom starters", :words => ["starter", "starters", "custom starter", "custom starters", "choose starter"], :rows => [
        { :head => "How", :text => "With a save already there, start a new game, say No to regular starters, then pick Custom." },
        { :head => "What", :text => "One Pokémon, or a fusion you pick." },
        { :head => "Triple fusion", :text => "Also a choice under Custom.", :needs => %w[F-FUSION-01_FusionRules] }] },
      { :id => :export, :name => "Export, import, boxes", :words => ["export", "import", "duplicate", "clone", "boxes", "box limit", "more boxes", "buy box"], :rows => [
        { :head => "Export", :text => "PC or party > Kuray Actions > Export. Or the PC box's name, for a whole box.", :needs => %w[F-PC-02_ImportExport] },
        { :head => "Import", :text => "The PC box's name > Import. Files go in ExportedPokemons, in the game folder.", :needs => %w[F-PC-02_ImportExport] },
        { :head => "Delete After", :text => "Off: the Pokémon stays, so importing makes a copy.", :setting => "Delete on Export" },
        { :head => "Debug Exclusive", :text => "On: export and import only show in debug mode.", :setting => "Debug Exclusive" },
        { :head => "More boxes", :text => "The PC box's name > Buy Box.", :needs => %w[F-PC-01_PCExtras] }] },
      { :id => :features, :name => "What KIF adds", :words => ["features", "feature list", "what is new", "whats new", "new features", "kif features", "mods", "mod settings", "mod options"], :rows => [
        { :head => "Options", :text => "The settings of every module that is On, with what each does." },
        { :head => "Options > Modules", :text => "Turns whole groups of KIF features on or off." },
        { :head => "Mods", :text => "Each mod's settings are in Options > Mods." },
        { :head => "Full list", :text => "KIF_Features.md, in the game folder." }] },
      { :id => :status, :name => "Status problems", :words => ["status", "status effects", "status conditions", "burn", "burned", "burnt", "poison status", "poisoned", "badly poisoned", "toxic poison", "paralysis", "paralyzed", "paralysed", "paralyze", "asleep", "sleep turns", "freeze", "frozen", "thaw"], :rows => [
        { :head => "Burn", :text => "Loses 1/8 of its HP each turn, and its physical moves do half damage. Fire types can't be burned." },
        { :head => "Poison", :text => "Loses 1/8 of its HP each turn. Bad poison starts at 1/16 and grows by 1/16 a turn. Not on Poison or Steel types." },
        { :head => "Paralysis", :text => "A quarter of its Speed, and it can't move 1 turn in 4. Electric types can't be paralyzed." },
        { :head => "Sleep", :text => "Can't move for 1 to 3 turns.", :if => proc { !KIF::Mechanics.drowsy_in_battle? } },
        { :head => "Freeze", :text => "Can't move. Each turn it has a 1 in 5 chance to thaw. Ice types can't be frozen.", :if => proc { !KIF::Mechanics.frostbite_in_battle? } },
        { :head => "Frostbite", :text => "Freezing becomes Frostbite: the Pokémon can still act, loses HP each turn and deals half special damage. Ice types can't get it.", :if => proc { KIF::Mechanics.frostbite_in_battle? } },
        { :head => "Frostbite", :setting => "Frostbite", :if => proc { !KIF::Mechanics.frostbite? } },
        { :head => "Drowsy", :setting => "Drowsy" }] },
      { :id => :crits, :name => "Critical hits", :words => ["critical", "critical hit", "critical hits", "crit", "crits", "crit rate", "crit chance", "critical rate"], :rows => [
        { :head => "Damage", :text => "x1.5. Ignores the target's Defense boosts, Reflect and Light Screen, and the user's Attack drops." },
        { :head => "Chance", :text => "1 in 24. One step up is 1 in 8, two steps 1 in 2, three steps always." },
        { :head => "Steps", :text => "A move with a high critical-hit rate, Super Luck, Scope Lens and Razor Claw add one each. Focus Energy adds two." }] },
      { :id => :catching, :name => "Catching Pokémon", :words => ["catch", "catching", "capture", "catch rate", "catch chance", "capture rate", "how to catch", "last ball", "critical capture", "critical catch"], :rows => [
        { :head => "HP", :text => "At 1 HP it is about 3 times as easy to catch as at full HP." },
        { :head => "Status", :text => "Asleep or frozen: x2.5. Burned, poisoned or paralyzed: x1.5." },
        { :head => "Last ball", :text => "Your last ball of a kind has a better chance, and it always catches a shiny." },
        { :head => "Critical Captures", :setting => "Critical Captures" }] },
      { :id => :rematches, :name => "Rematches", :words => ["rematch", "rematches", "gym rematch", "rematch gym leaders", "fight again", "battle again", "fighting arena"], :rows => [
        { :head => "Gym Leaders", :text => "Kanto's first seven: once you are Champion. Each leader's page says where to find them and when.", :if => proc { Settings::KANTO } },
        { :head => "Giovanni and Johto", :text => "After you beat Gold on Mt. Silver.", :if => proc { Settings::KANTO } },
        { :head => "Where you fight", :text => "Vermillion City, in the Fighting Arena.", :if => proc { Settings::KANTO } },
        { :head => "Elite Four", :text => "Go through the Pokémon League again." },
        { :head => "League ranks", :text => "Once you are Champion, the League asks which rank you want.", :if => proc { league_rematch_tiers_supported } }] },
      { :id => :quests, :name => "Hotel quests", :words => ["quest", "quests", "hotel", "hotels", "hotel quest", "quest rewards", "quest reward", "side quests"], :rows => [
        { :head => "Rewards", :text => "Ask in a hotel. You get one after 1, 5, 10, 15, 20, 30, 50 and 60 quests.", :if => proc { QUEST_REWARDS.map(&:nb_quests) == [1, 5, 10, 15, 20, 30, 50, 60] } },
        { :head => "What they are", :text => "Flash, Amulet Coin, Lantern, 3 Linking Cords, Sleeping Bag, Mist Stone, GS Ball, Master Ball.", :item => [:AMULETCOIN, "given"], :if => proc { Settings::KANTO } },
        { :head => "Already in your Bag?", :text => "Then you never get that reward, unless it is the Mist Stone or the Master Ball. Put the item in the PC before you ask." }] },
      { :id => :saves, :name => "Where saves are", :words => ["saves", "save files", "save folder", "save location", "save data", "where are saves", "find save", "transfer save", "appdata"], :rows => [
        { :head => "Windows", :text => "%APPDATA%\\KIF. Paste that into the Explorer's address bar." },
        { :head => "Save Backups", :setting => "Save Backups" },
        { :head => "Autosave", :setting => "Autosave" }] },
      { :id => :debug, :name => "Debug and Magic Boots", :words => ["debug mode", "debug menu", "magic boots", "walk through walls", "rickroll", "debug", "cheat", "cheats"], :rows => [
        { :head => "DEBUG", :text => "Turns on the game's debug menus.", :setting => "DEBUG" },
        { :head => "Magic Boots", :text => "Own Pokémon 1 to 501, then see the game creator in Celadon Condominiums. Not on randomized saves.", :at => [506, 1, "MAGICBOOTS"] },
        { :head => "Using them", :text => "Use them from the Bag, then hold Ctrl to walk through walls." }] },
      { :id => :bug, :name => "Reporting a bug", :words => ["report bug", "report a bug", "bug report", "logs", "log", "log file", "crash", "crashed", "error log", "save file"], :rows => [
        { :head => "Logs folder", :text => "In the game folder. Send KIF_log.txt, and KIF_errorlog.txt after a crash." },
        { :head => "Restarted since?", :text => "KIF_log_previous.txt is the session before." },
        { :head => "Your save", :text => "Windows: %APPDATA%\\KIF." }] }
    ].freeze

    # what players call a setting
    SETTING_WORDS = {
      "Battle Style" => ["set style", "shift style", "set mode"],
      "Move Effectiveness" => ["super effective", "effectiveness"],
      "Your Pokémon in gyms" => ["6 pokemon gym", "gym team size", "full team gym", "6 vs gym"],
      "Big Pokémon Icons" => ["party icons", "big icons"],
      "Auto-Battle" => ["fights by itself", "autobattle"],
      "EBDX Battles" => ["new battle ui", "new battle menu", "old battle ui", "old battle menu", "battle ui"],
      "Show Lv. in BSM" => ["bsm"]
    }.freeze

    # the 2/3 and 1/3 split counts (Base Stats is Off)
    def self.pif_fusion_stats?
      return !KIF::Modules.active?("F-FUSION-01_FusionRules") || $PokemonSystem.custom_bst.to_i == 0
    end

    # [item, how it's had] of a row, or nil
    def self.service_item(r)
      return r[:item] if r[:item]
      return nil unless r[:at] && r[:at][2] =~ /(ItemBall|ReceiveItem|PokemonMart|setPrice)\(\[?(?::|PBItems::)(\w+)/
      return [$2.to_sym, { "ItemBall" => "found", "ReceiveItem" => "given" }[$1] || "shop"]
    end

    def self.service(id)
      return { :id => id, :words => [], :rows => [{ :head => "Not in this game", :text => "" }] } if id.is_a?(Array)
      return helps.find { |s| s[:id] == id }
    end
  end
end
