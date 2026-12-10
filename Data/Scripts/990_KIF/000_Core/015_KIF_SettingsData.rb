#===============================================================================
# KIF Settings (new screen, 2026-10-16) – where every setting goes
# Sections in the sidebar, headings inside them, and the shorter names a row
# gets under its heading.
# PIF's own options (System & Audio, Gameplay, Visuals & Content, Challenge
# Options) are placed here too: the screen replaces Options entirely.
# A setting not listed here still shows: it lands under "Other" in Game, so
# a new feature's setting is never lost.
#===============================================================================
module KIF
  module SettingsScreen
    # [id, label, colour, [[heading, [setting names as registered]], ...]]
    SECTIONS = [
      [:shinies, "Shinies", [220, 180, 60], [
        ["Odds", ["Wild Shiny Odds", "Shiny Gamble Odds", "Shiny Trainer Pokémon"]],
        ["Look", ["Shiny Colors", "PIF's Improved Shinies", "Shiny Fuse Dye", "Shiny Filter",
                  "Shiny Icons", "Shiny Animation"]],
        ["Poké Radar", ["PokeRadar+", "Radar Chain Count", "Multi-Battle Radar"]],
        ["Speed", ["Shiny Cache"]]]],
      [:battles, "Battles", [210, 80, 80], [
        ["Format", ["Battle Format", "Format Applies To", "Battle Style"]],
        ["Auto-Battle", ["Auto-Battle", "Auto-Battle Shiny Stop", "Auto-Battle Switching",
                         "Auto-Battle Level Up", "Auto-Battle New Moves", "Auto-Battle Evolutions"]],
        ["Mechanics", ["Battle AI", "Damage Variance", "Modern Hail", "Weather Setter Immunity", "Frostbite", "Drowsy", "Pre-Status",
                       "Bug Type Buffs", "Ice Type Buffs"]],
        ["Gyms", ["Gym Leader teams", "Your Pokémon in gyms"]],
        ["Screens", ["Battle Info", "Foe Info", "Move Effectiveness", "Show Lv. in BSM", "Level Up Stats"]],
        ["EBDX", ["EBDX Battles", "EBDX Camera Zoom", "EBDX Stat Stage Icons", "EBDX Own Trainer Animation"]]]],
      [:pokemon, "Pokémon", [90, 170, 100], [
        ["Levels and EXP", ["Level Cap", "Cap Behavior", "Trainer Exp. Boost", "ExpAll Redistribution"]],
        ["EVs and IVs", ["No-EVs Mode", "Max IVs Mode", "EVs Train Mode", "EV Allocation"]],
        ["Catching", ["Prompt Nicknames", "Critical Captures", "Rocket Mode", "Skip Caught Prompt",
                      "Recover Consumables", "Items to Bag"]],
        ["Fusion", ["Fusion BaseStats", "NPC Fusion BaseStats", "Self-Fusion Stat Boost",
                    "Dominant Fusion Types", "Unfuse Traded"]],
        ["Breeding and moves", ["Head Legendary Breeding", "Legendary Breeding", "Fusion Egg Odds", "Fusion Egg Chance", "Event Moves",
                                "Egg Moves", "Enable EvoLock"]],
        ["K-Eggs", ["K-Eggs Usage", "K-Eggs 1st Form Only", "K-Eggs Rarity", "K-Eggs Fusion Odds", "K-Eggs Fusion Pool",
                    "K-Eggs Rewards"]]]],
      [:graphics, "Graphics", [110, 120, 220], [
        ["Battle", ["Battle Animations", "Battle Movement", "Battle Camera", "Type Icons (Enemy)", "Type Icons (Player)", "Type Display", "Swap BattleGUI"]],
        ["Sprites", ["Random Sprites", "Joke Sprites", "Custom Eggs", "Fusion Icons"]],
        ["Screens", ["Fusion Screen", "Fusion Preview", "Big Pokémon Icons", "Summary IVs/EVs", "Dark Mode"]],
        ["Pokédex", ["Autogen dex entries", "Improved Pokédex", "Dex Evolutions", "Dex Sprite Select", "Evolution Sprites"]],
        ["Text", ["Game's Font", "Speech Frame"]],
        ["Overworld", ["Widescreen", "Map Zoom"]]]],
      [:selfbattle, "Self-Battle", [200, 120, 60], [
        ["Self-Battle", ["Battle Size", "Player Size", "Level", "Team Select", "Limitless Select",
                         "Randomize Team", "Randomize Share", "Players Folder", "Battle Loop", "Stat Tracker"]],
        ["Import", ["Import Level", "Import De-Evolve", "Import as Egg", "Import Without Deletion",
                    "Import Sprite on Import"]],
        ["Export", ["Delete on Export", "Export Sprite on Export"]]]],
      [:challenges, "Challenges", [160, 80, 180], [
        ["Rules", ["Level caps", "No reviving", "No heals (battles)", "No heals (overworld)", "Unobtainable Pokémon"]],
        ["KIF challenges", ["Metronome Madness", "Letdown", "Letdown Player Only", "Berserker"]],
        ["Nuzlocke", ["Nuzlocke", "Fainted Pokémon", "Nuzlocke whiteout", "Dupes clause", "Shiny clause", "Gift Pokémon", "Kuray Shop", "Safari Zone", "Nuzlocke Graveyard"]],
        ["Soul Link", ["Soul Link", "Link mode", "Soul Link type rule", "Soul Link party rule"]]]],
      [:game, "Game", [70, 160, 170], [
        ["Difficulty", ["Difficulty"]],
        ["Movement", ["Default Movement", "Quick HMs"]],
        ["Speed-up", ["Speed-up type", "Speed-up (Overworld)", "Speed-up (Battles)"]],
        ["Randomizer", ["Randomizer"]],
        ["Kuray Shop", ["Streamer's Dream", "Kuray QoL"]],
        ["World", ["Overworld Poison", "Tutor.net"]],
        ["Saves", ["Autosave", "Quicksave", "Save Backups", "Hatch to PC Prompt"]],
        ["Fun", ["Kuray's Shenanigans"]]]],
      [:system, "System", [130, 140, 155], [
        ["Audio", ["Music Volume", "SE Volume"]],
        ["Screen", ["Screen Size", "Device"]],
        ["Text", ["Text Speed", "Text Entry"]],
        ["Controls", ["Mouse", "Click to move", "Touch controls", "Tap to move"]],
        ["Multiplayer", ["Multiplayer", "Players", "Use partners' sprites", "Co-op: hold attacks for a ball", "Co-op: second ball", "Co-op: bigger trainer teams"]],
        ["Updates and downloads", ["Updates", "Check for Updates", "Update history", "Download data"]],
        ["Test builds", ["Test Code"]],
        ["Speed", ["Frame rate", "Sprite File Cache"]],
        ["Start-up", ["Skip intro", "Title screen"]],
        ["Files", ["Imported Archives"]],
        ["Mod safety", ["Mod protection", "About mod safety", "Mod Dev mode", "Mod tools"]],
        ["Advanced", ["Increment Slider by", "Debug Exclusive", "DEBUG"]]]],
      [:modules, "Modules", [180, 120, 90], []],
      [:mods, "Mods", [90, 140, 210], []],
      [:presets, "Presets", [180, 150, 110], []],
    ]

    # Shorter names under their heading (only where the heading says it)
    RENAMES = {
      "Wild Shiny Odds" => "Wild Odds", "Shiny Gamble Odds" => "Gamble Odds",
      "Shiny Trainer Pokémon" => "Trainer Pokémon", "Shiny Colors" => "Colours",
      "PIF's Improved Shinies" => "PIF's Shinies", "Shiny Fuse Dye" => "Fuse Dye",
      "Shiny Filter" => "Filter", "Shiny Icons" => "Icons", "Shiny Animation" => "Animation",
      "PokeRadar+" => "Radar+", "Radar Chain Count" => "Chain Count",
      "Multi-Battle Radar" => "Multi-Battle",
      "Auto-Battle Shiny Stop" => "Stop on Shiny", "Auto-Battle Switching" => "Switching",
      "Auto-Battle Level Up" => "Level Up", "Auto-Battle New Moves" => "New Moves",
      "Auto-Battle Evolutions" => "Evolutions",
      "Gym Leader teams" => "Leader Teams", "Your Pokémon in gyms" => "Your Pokémon",
      "EBDX Camera Zoom" => "Camera Zoom",
      "EBDX Stat Stage Icons" => "Stat Stage Icons", "EBDX Own Trainer Animation" => "Own Trainer Animation",
      "Trainer Exp. Boost" => "Trainer EXP Boost", "ExpAll Redistribution" => "EXP All Sharing",
      "No-EVs Mode" => "No EVs", "Max IVs Mode" => "Max IVs", "EVs Train Mode" => "EV Training",
      "Fusion BaseStats" => "Base Stats", "NPC Fusion BaseStats" => "NPC Base Stats",
      "Self-Fusion Stat Boost" => "Self-Fusion Boost", "Dominant Fusion Types" => "Dominant Types",
      "K-Eggs Usage" => "Usage", "K-Eggs 1st Form Only" => "1st Form Only", "K-Eggs Rarity" => "Rarity", "K-Eggs Fusion Odds" => "Fusion Odds",
      "K-Eggs Fusion Pool" => "Fusion Pool", "K-Eggs Rewards" => "Rewards",
      "Dex Evolutions" => "Evolutions",
      "Dex Sprite Select" => "Sprite Select",
      "Import Level" => "Level", "Import De-Evolve" => "De-Evolve", "Import as Egg" => "As Egg",
      "Import Without Deletion" => "Keep the File", "Import Sprite on Import" => "Sprite",
      "Delete on Export" => "Delete After", "Export Sprite on Export" => "Sprite",
      "Letdown Player Only" => "Letdown: You Only",
      "Speed-up type" => "Type", "Type Display" => "Type Icons",
      "Speed-up (Overworld)" => "Overworld", "Speed-up (Battles)" => "Battles",
      "Battle Animations" => "Animations", "Battle Movement" => "Movement",
      "Autogen dex entries" => "Autogen Entries",
    }

    # Rows shown only while another setting allows them (name => proc, true = hide).
    # A row that is On never hides, so it can always be turned Off.
    HIDE_IF = {
      # Type Display took over PIF's Battle Type Icons (its "PIF" choice)
      "Type Icons (Enemy)" => proc { true },
      # Mod protection runs quietly in the background
      "Mod protection"     => proc { true },
      "About mod safety"   => proc { true },
      "EV Allocation"      => proc { $PokemonSystem.noevsmode.to_i == 1 && $PokemonSystem.ev_alloc.to_i == 0 },
      "EVs Train Mode"     => proc { $PokemonSystem.noevsmode.to_i == 1 && $PokemonSystem.evstrain.to_i == 0 },
      "Legendary Breeding" => proc { $PokemonSystem.legendarybreed.to_i == 0 && $PokemonSystem.kif_legendarybreed.to_i == 0 },
      "Fusion Egg Chance"  => proc { $PokemonSystem.kif_fusioneggs.to_i == 0 },
      # KIF's Level Cap and Nuzlocke replace PIF's two rules
      "Level caps"         => proc { $PokemonSystem.level_caps.to_i == 0 },
      "No reviving"        => proc { !$PokemonSystem.no_reviving },
      # Dependent settings: auto-hide when parent setting is Off
      "EBDX Camera Zoom"           => proc { $PokemonSystem.mp_ebdx_enabled.to_i == 0 },
      "EBDX Stat Stage Icons"      => proc { $PokemonSystem.mp_ebdx_enabled.to_i == 0 },
      "EBDX Own Trainer Animation" => proc { $PokemonSystem.mp_ebdx_enabled.to_i == 0 },
      "Fainted Pokémon"            => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Nuzlocke whiteout"          => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Dupes clause"               => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Shiny clause"               => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Gift Pokémon"               => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Kuray Shop"                 => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Safari Zone"                => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Nuzlocke Graveyard"         => proc { $PokemonSystem.ch_nuzlocke.to_i == 0 },
      "Link mode"                  => proc { $PokemonSystem.ch_soullink.to_i == 0 },
      "Soul Link type rule"        => proc { $PokemonSystem.ch_soullink.to_i == 0 },
      "Soul Link party rule"       => proc { $PokemonSystem.ch_soullink.to_i == 0 },
      "Auto-Battle Shiny Stop"     => proc { $PokemonSystem.autobattler.to_i == 0 },
      "Auto-Battle Switching"      => proc { $PokemonSystem.autobattler.to_i == 0 },
      "Auto-Battle Level Up"       => proc { $PokemonSystem.autobattler.to_i == 0 },
      "Auto-Battle New Moves"      => proc { $PokemonSystem.autobattler.to_i == 0 },
      "Auto-Battle Evolutions"     => proc { $PokemonSystem.autobattler.to_i == 0 },
      "Cap Behavior"               => proc { $PokemonSystem.kuraylevelcap.to_i == 0 },
      "Letdown Player Only"        => proc { $PokemonSystem.ch_letdown.to_i == 0 },
      "Format Applies To"          => proc { $PokemonSystem.force_double_wild.to_i == 0 },
      "Foe Info"                   => proc { $PokemonSystem.kif_battleinfo.to_i == 0 },
      "Radar Chain Count"          => proc { $PokemonSystem.pokeradarplus.to_i == 0 },
      "Multi-Battle Radar"         => proc { $PokemonSystem.pokeradarplus.to_i == 0 },
      "Players"                    => proc { $PokemonSystem.kif_multiplayer.to_i == 0 },
      "Use partners' sprites"      => proc { $PokemonSystem.kif_multiplayer.to_i == 0 },
      "Co-op: hold attacks for a ball" => proc { $PokemonSystem.kif_multiplayer.to_i == 0 },
      "Co-op: second ball"         => proc { $PokemonSystem.kif_multiplayer.to_i == 0 },
      "Co-op: bigger trainer teams" => proc { $PokemonSystem.kif_multiplayer.to_i == 0 },
    }

    # Rows that can't be changed while another setting is On
    # (name => proc returning the reason shown in the description, or nil)
    GREY_IF = {
      "EVs Train Mode"    => proc { "Turn EV Allocation Off first: it already decides where EVs go." if $PokemonSystem.ev_alloc.to_i == 1 && $PokemonSystem.evstrain.to_i == 0 },
      "EV Allocation"     => proc { "Turn EV Training Off first: with it, battles give no EVs to spend." if $PokemonSystem.evstrain.to_i == 1 && $PokemonSystem.ev_alloc.to_i == 0 },
      "Nuzlocke"          => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Fainted Pokémon"   => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Nuzlocke whiteout" => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Dupes clause"      => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Shiny clause"      => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Gift Pokémon"      => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Kuray Shop"        => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
      "Safari Zone"       => proc { "Nuzlocke rules are locked in at save start." if defined?(KIF::Nuzlocke) && KIF::Nuzlocke.locked? },
    }

    def self.hidden_row?(name)
      rule = HIDE_IF[name]
      return rule ? !!(rule.call rescue false) : false
    end

    def self.grey_reason(opt)
      rule = opt.respond_to?(:name) ? GREY_IF[opt.name.to_s.strip] : nil
      return rule ? (rule.call rescue nil) : nil
    end
  end
end
