#===============================================================================
# C-RAND-01 – the Randomizer screen (replaces PIF's RandomizerOptionsScene,
# which PIF's events open when a randomized save is made). Also reachable from
# Extras settings on saves started as randomized saves. Built from the game's
# own option windows, so it follows the player's frame and dark mode.
#===============================================================================
module KIF
  module Rand
    # Button whose name is worked out when drawn ("Pokémon (On)")
    class DynButton < ButtonOption
      def initialize(name_proc, press, description = "")
        super("", press, description)
        @name_proc = name_proc
      end

      def name
        return @name_proc.call
      end
    end

    # A setting row; "*" after the name = changed, not applied yet
    class MarkedEnum < EnumOption
      def initialize(key, *args)
        @kif_key = key
        super(*args)
      end

      def name
        return KIF::Rand.respond_to?(:mark) ? KIF::Rand.mark(@kif_key, @name) : @name
      end
    end

    def self.on_off(on)
      return on ? _INTL("On") : _INTL("Off")
    end

    def self.page_state(page)
      case page
      when :pokemon then return on_off(pokemon_parts_on?)
      when :trainers then return on_off(get(:trainers) > 0)
      when :gyms then return on_off(get(:gyms) == 1)
      when :items then return on_off(sw(SWITCH_RANDOM_ITEMS_GENERAL))
      when :data then return on_off(dget(:types) > 0 || dget(:moves_follow) == 1 || dget(:tms_follow) == 1 || dget(:abilities) > 0 || dget(:stats) > 0)
      when :evolutions then return on_off(dget(:evolutions) > 0)
      when :exclusions then return (bans(:pokemon).length + bans(:moves).length + bans(:abilities).length).to_s
      end
      return ""
    end

    def self.enum(key, name, values, descs)
      return MarkedEnum.new(key, name, values,
                            proc { (KIF::Rand.get(key) rescue 0).clamp(0, values.length - 1) },
                            proc { |v| KIF::Rand.set(key, v) }, descs)
    end

    def self.onoff(key, name, desc_off, desc_on)
      return enum(key, name, [_INTL("Off"), _INTL("On")], [desc_off, desc_on])
    end

    # Monotype (021): 20 choices, picked from a list
    def self.monotype_row
      return DynButton.new(proc { KIF::Rand.mark(:mono, _INTL("Monotype: {1}", mono_label(get(:mono)))) },
                           proc {
                             labels = (0..MONO_RANDOM).map { |v| mono_label(v) }
                             i = pbMessage(_INTL("Which type? Random picks one from the seed."), labels + [_INTL("Cancel")], labels.length + 1)
                             set(:mono, i) if i && i >= 0 && i < labels.length
                           },
                           _INTL("A monotype run: the Pokémon you get (wild, starters, gifts, trades, K-Eggs) are of one type, and only that type stays in your party. Turn on the Pokémon parts above for them to follow it."))
    end

    # 3-digit number (each digit 0-9) instead of a slider
    def self.slider(key, name, desc)
      return DynButton.new(proc { KIF::Rand.mark(key, sprintf("%s: %03d", name, KIF::Rand.get(key))) },
                           proc {
                             params = ChooseNumberParams.new
                             params.setRange(0, 999)
                             params.setMaxDigits(3)
                             params.setInitialValue(KIF::Rand.get(key))
                             params.setCancelValue(KIF::Rand.get(key))
                             KIF::Rand.digit_wrap = true
                             begin
                               v = pbMessageChooseNumber(_INTL("{1} (0-999)? Up/Down: digit, Left/Right: move.", name), params)
                             ensure
                               KIF::Rand.digit_wrap = false
                             end
                             KIF::Rand.set(key, v)
                           }, desc)
    end

    # the randomizer pages open now, innermost last
    def self.page_stack
      return @page_stack ||= []
    end

    def self.open_page(title, desc, color, &builder)
      pbFadeOutIn {
        scene = KifRandPageScene.new(title, desc, color, builder)
        PokemonOptionScreen.new(scene).pbStartScreen
      }
    end

    GREEN = [Color.new(70, 170, 40), Color.new(40, 100, 20)]

    def self.page_pokemon
      open_page(_INTL("Randomizer: Pokémon"), _INTL("Which Pokémon are randomized, and how."), GREEN) {
        [
          enum(:wild_mode, _INTL("Wild encounters"),
               [_INTL("Off"), _INTL("Swap"), _INTL("Route"), _INTL("Dynamic"), _INTL("Dynamic Route")],
               [_INTL("Wild Pokémon are not randomized."),
                _INTL("Each species becomes one other species everywhere."),
                _INTL("Every route rolls its own Pokémon."),
                _INTL("Every encounter rolls its own Pokémon on the spot, within the Strength range."),
                _INTL("Like Route, but a route rolls new Pokémon every time you enter it. Leave, and they may be gone for good.")]),
          enum(:starters, _INTL("Starters"), [_INTL("Off"), _INTL("1st"), _INTL("Any")],
               [_INTL("The starters are not randomized."),
                _INTL("The starters are random first-stage Pokémon."),
                _INTL("The starters can be any Pokémon.")]),
          onoff(:statics, _INTL("Static encounters"),
                _INTL("Overworld Pokémon (legendaries included) are not randomized."),
                _INTL("Overworld Pokémon (legendaries included) are randomized.")),
          onoff(:gifts, _INTL("Gift Pokémon"),
                _INTL("Pokémon given to you are not randomized."),
                _INTL("Pokémon given to you are randomized.")),
          enum(:trades, _INTL("Trades"), [_INTL("Off"), _INTL("Swap"), _INTL("Random")],
               [_INTL("Pokémon from in-game trades are not randomized."),
                _INTL("You get what the traded Pokémon became in the swap table (fusions part by part)."),
                _INTL("Every trade rolls its own Pokémon within the Strength range.")]),
          enum(:npc_requests, _INTL("NPC requests"), [_INTL("Original"), _INTL("Swapped"), _INTL("Any")],
               [_INTL("Trades and quests that ask for a Pokémon want that exact Pokémon."),
                _INTL("They want what that Pokémon became (Swap mode), and say so. Other modes: any Pokémon."),
                _INTL("Any Pokémon is accepted when an NPC asks for a specific one.")]),
          slider(:wild_bst, _INTL("Strength range"),
                 _INTL("How close in base stat total a replacement must be (Swap, Route and Dynamic). 999 = anything.")),
          onoff(:wild_legend, _INTL("Legendaries"),
                _INTL("Only legendaries become legendaries."),
                _INTL("Any Pokémon can become a legendary.")),
          onoff(:wild_custom, _INTL("Custom sprites only"),
                _INTL("Fusions can use auto-generated sprites."),
                _INTL("Fusions only use ones with a custom sprite.")),
          onoff(:fuse_all, _INTL("Fuse everything"),
                _INTL("Wild Pokémon can be unfused."),
                _INTL("All wild Pokémon are already fused.")),
          monotype_row
        ]
      }
    end

    def self.page_trainers
      open_page(_INTL("Randomizer: Trainers"), _INTL("Trainer teams."), nil) {
        [
          enum(:trainers, _INTL("Trainers"), [_INTL("Off"), _INTL("Random"), _INTL("Follow wild")],
               [_INTL("Trainer teams are not randomized."),
                _INTL("Every trainer's Pokémon are rolled on their own."),
                _INTL("Trainer Pokémon follow the wild swap table: a trainer's Pidgey becomes whatever wild Pidgey became.")]),
          slider(:trainer_bst, _INTL("Strength range"),
                 _INTL("How close in base stat total a replacement must be. 999 = anything.")),
          onoff(:trainer_custom, _INTL("Custom sprites only"),
                _INTL("Trainer teams can use auto-generated sprites."),
                _INTL("Trainer teams only use Pokémon with a custom sprite.")),
          onoff(:ref_filter, _INTL("References filter"),
                _INTL("Trainer teams can use any custom sprite."),
                _INTL("Trainer teams only use sprites from the reference sets chosen below (needs Custom sprites only). Unfused, Fuse everything, Follow wild and the rival's team ignore it, as they ignore Custom sprites only.")),
          DynButton.new(proc { KIF::Rand.mark(:__refs, _INTL("Reference sets: {1}", KIF::Rand.ref_label)) },
                        proc { KIF::Rand.pick_references },
                        _INTL("Which reference sets the filter uses (all until you choose). The choice stays with this save and is not part of a settings code.")),
          onoff(:class_themes, _INTL("Class themes"),
                _INTL("Trainer classes can use any type."),
                _INTL("Every Pokémon of a themed class has its type: Bug Catchers use Bug types, Swimmers Water types, ...")),
          onoff(:theme_shuffle, _INTL("Shuffle themes"),
                _INTL("Classes keep their usual type (needs Class themes On)."),
                _INTL("Each class gets a random type instead, e.g. Bug Catchers using Fire types. Type Experts keep theirs.")),
          onoff(:extra_themes, _INTL("Extra class themes"),
                _INTL("Only the obvious classes are themed (Bug Catchers, Swimmers, Hikers, ...)."),
                _INTL("Also themes Scientists, Bikers, Burglars, Jugglers, Robots and a few more.")),
          onoff(:rival_team, _INTL("Rival keeps his team"),
                _INTL("The rival's team is rolled again for each battle."),
                _INTL("Each Pokémon in the rival's team gets one replacement for every battle, evolving as his team does.")),
          enum(:team_size, _INTL("Team size"), [_INTL("Same"), _INTL("+1"), _INTL("+2"), _INTL("Full")],
               [_INTL("Trainers keep their usual number of Pokémon."),
                _INTL("Trainers get 1 more Pokémon (up to 6), at the team's average level. Gym Leaders: see the Gyms page."),
                _INTL("Trainers get 2 more Pokémon (up to 6), at the team's average level. Gym Leaders: see the Gyms page."),
                _INTL("Every trainer has 6 Pokémon. The extras join at the team's average level. Gym Leaders: see the Gyms page.")]),
          onoff(:trainer_fuse, _INTL("Fuse everything"),
                _INTL("Trainer Pokémon can be unfused."),
                _INTL("Every trainer Pokémon is a fusion.")),
          enum(:unfused, _INTL("Unfused Pokémon"), [_INTL("Normal"), _INTL("25%"), _INTL("50%"), _INTL("75%"), _INTL("All")],
               [_INTL("The game's own odds: nearly every trainer Pokémon is a fusion."),
                _INTL("About 1 in 4 trainer Pokémon is a plain, unfused Pokémon."),
                _INTL("About half of trainer Pokémon are plain, unfused Pokémon."),
                _INTL("About 3 in 4 trainer Pokémon are plain, unfused Pokémon."),
                _INTL("Every trainer Pokémon is a plain, unfused Pokémon (Fuse everything wins if both are on).")]),
          ButtonOption.new(_INTL("Class theme list"), proc {
            KIF::Rand.show_lines(_INTL("Class themes"), KIF::Rand.class_theme_lines)
          }, _INTL("Which type each trainer class uses. Gym leaders use the Gyms page."))
        ]
      }
      check_references
    end

    # The References filter works on the custom sprite list (as in PIF: ask, then turn one off)
    def self.check_references
      return unless sw(SWITCH_RANDOM_REFERENCE_SPRITES) && !sw(600)
      pbMessage(_INTL("The References filter needs Custom sprites only to work."))
      if pbConfirmMessage(_INTL("Turn on Custom sprites only?"))
        setsw(600, true)
      else
        setsw(SWITCH_RANDOM_REFERENCE_SPRITES, false)
        pbMessage(_INTL("The References filter was turned off."))
      end
    end

    def self.page_gyms
      open_page(_INTL("Randomizer: Gyms"), _INTL("Gym trainers and leaders (needs Trainers on)."), nil) {
        [
          onoff(:gyms, _INTL("Gym trainers"),
                _INTL("Gym teams are randomized like other trainers."),
                _INTL("Gym teams stick to the gym's type.")),
          onoff(:gym_custom, _INTL("Custom sprites only"),
                _INTL("Gym teams can use auto-generated sprites."),
                _INTL("Gym teams only use Pokémon with a custom sprite.")),
          onoff(:gym_types, _INTL("Gym types"),
                _INTL("Gyms keep their usual types."),
                _INTL("Gym types are shuffled.")),
          onoff(:gym_each, _INTL("Rerandomize each battle"),
                _INTL("Gym teams stay the same each try."),
                _INTL("Gym teams change on every try.")),
          enum(:leader_size, _INTL("Leader team size"), [_INTL("Same"), _INTL("+1"), _INTL("+2"), _INTL("Full")],
               [_INTL("Gym Leaders bring their usual number of Pokémon."),
                _INTL("Gym Leaders bring one more Pokémon, in every battle with them."),
                _INTL("Gym Leaders bring two more Pokémon, in every battle with them."),
                _INTL("Gym Leaders bring six Pokémon, in every battle with them.")])
        ]
      }
    end

    def self.page_items
      open_page(_INTL("Randomizer: Items"), _INTL("Items and TMs."), nil) {
        [
          enum(:item_mode, _INTL("Item mode"), [_INTL("Mapped"), _INTL("Dynamic")],
               [_INTL("Each item always becomes the same other item (every Potion is a Lure)."),
                _INTL("Every item ball, gift and shop rolls its own item. The same spot always gives the same item.")]),
          onoff(:found_items, _INTL("Found items"), _INTL("Items on the ground are normal."), _INTL("Items on the ground are randomized.")),
          onoff(:found_tms, _INTL("Found TMs"), _INTL("TMs on the ground are normal."), _INTL("TMs on the ground are randomized.")),
          onoff(:given_items, _INTL("Given items"), _INTL("Items from NPCs are normal."), _INTL("Items from NPCs are randomized (may break some quests).")),
          onoff(:given_tms, _INTL("Given TMs"), _INTL("TMs from NPCs are normal."), _INTL("TMs from NPCs are randomized.")),
          onoff(:shop_items, _INTL("Shop items"), _INTL("Shops sell their usual items."), _INTL("Shop stock is randomized.")),
          enum(:held_items, _INTL("Trainer held items"), [_INTL("Off"), _INTL("Random"), _INTL("Fixed")],
               [_INTL("Trainers hold their usual items."),
                _INTL("Trainers hold a random item, new every battle."),
                _INTL("Each trainer's Pokémon hold a random item, the same every battle.")]),
          onoff(:keep_categories, _INTL("Keep categories"),
                _INTL("Any item can become any other item."),
                _INTL("Balls stay balls, medicine stays medicine, berries stay berries, and so on for held items, TMs and the rest.")),
          onoff(:shop_basics, _INTL("Keep shop basics"),
                _INTL("Poké Balls and Splicers can be randomized out of shops too."),
                _INTL("Poké Balls and Splicers stay buyable.")),
          DynButton.new(proc { KIF::Rand.mark(:__ban_items, _INTL("Banned items ({1})", KIF::Rand.item_bans.length)) },
                        proc { KIF::Rand.ban_picker(:items, _INTL("Banned items")) },
                        _INTL("Items that are never a random result. Starts with items that have no use in PIF."))
        ]
      }
    end

    def self.page_data
      open_page(_INTL("Randomizer: Pokémon data"), _INTL("Types, moves, abilities and base stats. Fusions follow."), GREEN) {
        [
          enum(:types, _INTL("Types"), [_INTL("Same"), _INTL("Random"), _INTL("Dual")],
               [_INTL("Types stay the same."),
                _INTL("Each evolution family gets new types."),
                _INTL("New types, and every Pokémon gets two.")]),
          enum(:type_orig, _INTL("Original type"), [_INTL("Allowed"), _INTL("Never")],
               [_INTL("A Pokémon may roll its own type again."),
                _INTL("A Pokémon never keeps its original types.")]),
          onoff(:moves_follow, _INTL("Moves follow type"),
                _INTL("Level-up and egg moves stay the same."),
                _INTL("Moves of the old type become the new type's, same level, similar power.")),
          onoff(:tms_follow, _INTL("TMs follow type"),
                _INTL("TM and tutor compatibility stays the same."),
                _INTL("TM/tutor moves of the old type become the new type's.")),
          enum(:abilities, _INTL("Abilities"), [_INTL("Same"), _INTL("Random"), _INTL("Flavour"), _INTL("Bound")],
               [_INTL("Abilities stay the same."),
                _INTL("Any ability."),
                _INTL("Type-flavoured: abilities themed on the Pokémon's types."),
                _INTL("Type-bound: only abilities Pokémon of its types have in the base game.")]),
          onoff(:no_selfharm, _INTL("No self-harm"),
                _INTL("Any ability can be picked."),
                _INTL("Never Truant, Slow Start, Defeatist, Klutz, Stall or weather that hurts its own type.")),
          enum(:abil_keep, _INTL("Keep originals"), [_INTL("None"), _INTL("Half")],
               [_INTL("Every ability is rolled."),
                _INTL("Half of each Pokémon's abilities stay its own (Forecast, Color Change...).")]),
          enum(:abil_tiers, _INTL("Ability tiers"), [_INTL("Off"), _INTL("On")],
               [_INTL("A rolled ability can be any power level."),
                _INTL("A rolled ability is close in power to the one it replaces (no Huge Power Slaking).")]),
          enum(:stats, _INTL("Base stats"), [_INTL("Same"), _INTL("Shuffle"), _INTL("Total"), _INTL("Chaos")],
               [_INTL("Base stats stay the same."),
                _INTL("Same numbers in a new order (the same order for the whole family)."),
                _INTL("Random spread with the same total (no stat very low or very high)."),
                _INTL("Every stat rolled from 1 to 255.")]),
          enum(:chaos_safety, _INTL("Chaos safety"), [_INTL("Off"), _INTL("Total"), _INTL("Each stat")],
               [_INTL("Chaos: an evolution can be weaker."),
                _INTL("Chaos: evolving never lowers the base stat total."),
                _INTL("Chaos: evolving never lowers any stat.")])
        ]
      }
    end

    def self.page_evolutions
      open_page(_INTL("Randomizer: Evolutions"), _INTL("Evolves into a higher stage or a Final. Levels and items stay the same."), GREEN) {
        [
          enum(:evolutions, _INTL("Evolutions"), [_INTL("Same"), _INTL("Random")],
               [_INTL("Evolutions stay the same."),
                _INTL("Evolves into a higher stage or a Final. Levels and items stay the same.")]),
          onoff(:evo_typed, _INTL("Type-themed"),
                _INTL("The evolution can be any type."),
                _INTL("The evolution shares a type with the Pokémon."))
        ]
      }
    end

    def self.page_exclusions
      open_page(_INTL("Randomizer: Exclusions"), _INTL("Pokémon, moves and abilities the randomizer never picks, and Pokémon you can't get."), nil) {
        [[:pokemon, _INTL("Banned Pokémon")], [:moves, _INTL("Banned moves")], [:abilities, _INTL("Banned abilities")]].map do |kind, label|
          DynButton.new(proc { KIF::Rand.mark(:"__ban_#{kind}", "#{label} (#{KIF::Rand.bans(kind).length})") },
                        proc { KIF::Rand.ban_picker(kind, label) },
                        _INTL("{1}: ban / unban   {2}/{3}: page   {4}: clear all", KIF::Keys.name(Input::USE), KIF::Keys.name(Input::JUMPUP), KIF::Keys.name(Input::JUMPDOWN), KIF::Keys.name(Input::ACTION)))
        end + [DynButton.new(proc { _INTL("Unobtainable Pokémon ({1})", KIF::Unobtainable.list.length) },
                             proc { KIF::Unobtainable.menu },
                             _INTL("Still in the shuffle, but you can't catch, hatch, get or evolve into them."))]
      }
    end

    def self.ban_entries(kind)
      @ban_entries ||= {}
      @ban_entries[kind] ||= case kind
        when :pokemon then base_species.map { |sp| [sp.species, sprintf("%03d %s", sp.id_number, sp.real_name)] }
        when :moves then move_pool.map { |m| [m.id, m.real_name] }.sort_by { |x| x[1] }
        when :items then (item_sources(false) + item_sources(true)).map { |i| [i.id, i.name] }.sort_by { |x| x[1] }
        else all_abilities.map { |a| [a, GameData::Ability.get(a).name] }.sort_by { |x| x[1] }
      end
    end

    # A: ban/unban, L/R: page, Z (Action): clear all, B: back (the list screen
    # is F-POKE-09's, which is always on)
    def self.ban_picker(kind, label)
      KIF::Unobtainable.picker(label, ban_entries(kind), bans(kind), _INTL("banned"))
    end

    # The page behind checks the same frame's Back press; one more input update
    # makes sure closing a list doesn't close that page too
    def self.eat_input
      Graphics.update
      Input.update
    end

    #---------------------------------------------------------------------------
    def self.seed_menu
      cmds = [_INTL("New random seed"), _INTL("Type a seed"), _INTL("Copy seed"), _INTL("Cancel")]
      case pbMessage(_INTL("Seed: {1}", format_seed), cmds, cmds.length)
      when 0
        self.seed = new_seed
        pbMessage(_INTL("New seed: {1}", format_seed))
      when 1
        text = pbMessageFreeText(_INTL("Seed (8 letters/numbers):"), format_seed, false, 9)
        s = parse_seed(text)
        if s
          self.seed = s
        elsif text && !text.strip.empty?
          pbMessage(_INTL("A seed is 8 letters and numbers (no I, O, 0 or 1)."))
        end
      when 2
        Input.clipboard = format_seed rescue nil
        pbMessage(_INTL("Seed copied."))
      end
    end

    def self.ask_save_preset
      name = pbMessageFreeText(_INTL("Preset name:"), "", false, 30)
      return unless name && !name.strip.empty?
      clean = preset_clean(name)
      if clean && preset_names.any? { |n| n.casecmp(clean) == 0 } &&   # Windows file names ignore case
         !pbConfirmMessage(_INTL("A preset called {1} already exists. Replace it?", clean))
        return
      end
      ok = save_preset(name)
      pbMessage(ok ? _INTL("Saved to the {1} folder.", preset_dir) : _INTL("Couldn't save that preset."))
    end

    def self.page_presets
      open_page(_INTL("Presets & sharing"), _INTL("Share or keep your randomizer settings."), nil) {
        [
          ButtonOption.new(_INTL("Copy settings code"), proc {
            begin
              Input.clipboard = KIF::Rand.settings_code
              pbMessage(_INTL("Copied: {1}", KIF::Rand.settings_code))
            rescue
              pbMessage(_INTL("Couldn't copy. The code is: {1}", KIF::Rand.settings_code))
            end
          }, _INTL("Copies the seed and every setting as one line.")),
          ButtonOption.new(_INTL("Paste settings code"), proc {
            text = (Input.clipboard rescue nil).to_s.strip
            res = KIF::Rand.parse_code(text)
            if !res
              pbMessage(_INTL("The clipboard doesn't hold a settings code (it starts with {1}).", KIF::Rand::CODE_PREFIX))
            elsif pbConfirmMessage(_INTL("Load these settings? Seed {1}.", KIF::Rand.format_seed(res[0])))
              KIF::Rand.apply_code(text)
              pbMessage(_INTL("Loaded. Use Randomize now for them to take effect."))
            end
          }, _INTL("Loads a settings code copied from someone else.")),
          ButtonOption.new(_INTL("Save as preset"), proc { KIF::Rand.ask_save_preset },
                           _INTL("Saves these settings as a file you can share.")),
          ButtonOption.new(_INTL("Built-in presets"), proc {
            list = KIF::Rand::BUILTIN_PRESETS
            i = pbMessage(_INTL("Which preset?"), list.map { |n, _d, _v| _INTL(n) } + [_INTL("Cancel")], list.length + 1)
            if i >= 0 && i < list.length &&
               pbConfirmMessage(_INTL("{1}: {2} Every other setting goes back to its default. Load it?", _INTL(list[i][0]), _INTL(list[i][1])))
              KIF::Rand.load_builtin(i)
              pbMessage(_INTL("Loaded. Use Randomize now for it to take effect."))
            end
          }, _INTL("Ready-made settings to start from: First Randomizer, Gym Challenge, Item Hunt, Fusion Frenzy, Dungeon Crawl, Total Chaos.")),
          ButtonOption.new(_INTL("Load preset"), proc {
            names = KIF::Rand.preset_names
            if names.empty?
              pbMessage(_INTL("No presets yet. They're kept in the {1} folder.", KIF::Rand.preset_dir))
            else
              i = pbMessage(_INTL("Which preset?"), names + [_INTL("Cancel")], names.length + 1)
              if i >= 0 && i < names.length
                ok = KIF::Rand.load_preset(names[i])
                pbMessage(ok ? _INTL("Loaded. Use Randomize now for it to take effect.") : _INTL("That preset couldn't be read."))
              end
            end
          }, _INTL("Loads one of your presets from the {1} folder.", KIF::Rand.preset_dir))
        ]
      }
    end

    #---------------------------------------------------------------------------
    # Randomize now: the same steps as Common Event 28, on the seed
    #---------------------------------------------------------------------------
    def self.randomize_now
      sync_masters
      setsw(SWITCH_RANDOMIZED_AT_LEAST_ONCE, true)
      self.log_suspended = true
      progress("Randomizing Pokémon data...", 0.2)
      if data_on?
        randomize_data
      else
        data[:species] = nil
        apply_data({})
      end
      Kernel.initRandomTypeArray
      if pokemon_parts_on?
        data[:dex_ok] = false
        Kernel.pbShuffleDex($game_variables[VAR_RANDOMIZER_WILD_POKE_BST])
        setsw(669, true)
        Kernel.randomizeWildPokemonByRoute if sw(SWITCH_RANDOM_WILD_AREA)
      elsif trainer_mode == 2
        # Follow wild with no wild part on: ensure_trainer_dex keeps any old
        # table, so make this seed's one now (as a new game's intro does)
        Kernel.pbShuffleDex($game_variables[VAR_RANDOMIZER_WILD_POKE_BST])
      end
      if sw(SWITCH_RANDOM_TRAINERS)
        sw(600) ? Kernel.pbShuffleTrainersCustom : Kernel.pbShuffleTrainers
        $PokemonGlobal.randomGymTrainersHash = {}
      end
      $PokemonGlobal.randomItemsHash = nil
      $PokemonGlobal.randomTMsHash = nil
      pbShuffleItems if sw(SWITCH_RANDOM_ITEMS) || sw(SWITCH_RANDOM_SHOP_ITEMS)
      pbShuffleTMs if sw(SWITCH_RANDOM_TMS)
      KIF::Rand.progress_done
    ensure
      self.log_suspended = false
      progress_done
      write_log
      data.delete(:droute)   # Dynamic Route: the map you're on is rolled again
      refresh_encounters
    end

    # The map you're standing on copied its encounter table when you entered
    # it; reload it so new Route results apply right away, not after leaving
    def self.refresh_encounters
      $PokemonEncounters.setup($game_map.map_id) if $PokemonEncounters && $game_map
    rescue => e
      KIF.log("Encounter refresh failed: #{e.message}")
    end
  end
end

module KIF
  module Rand
    @digit_wrap = false
    class << self
      attr_accessor :digit_wrap
    end
  end
end

# Strength range picker: each digit wraps on its own (0 down -> 9, 9 up -> 0)
# without touching the other digits (PIF's number box carries/borrows).
# Only while the randomizer's picker is open.
class Window_InputNumberPokemon
  alias kif_rand_update update unless method_defined?(:kif_rand_update)

  def update
    return kif_rand_update unless KIF::Rand.digit_wrap && self.active
    return kif_rand_update unless Input.repeat?(Input::UP) || Input.repeat?(Input::DOWN)
    digits = @digits_max + (@sign ? 1 : 0)
    return kif_rand_update if @index == 0 && @sign
    SpriteWindow_Base.instance_method(:update).bind(self).call
    place = 10 ** (digits - 1 - @index)
    d = (@number / place) % 10
    nd = Input.repeat?(Input::UP) ? (d + 1) % 10 : (d + 9) % 10
    @number += (nd - d) * place
    pbPlayCursorSE
    refresh
    @frame = (@frame + 1) % 30
  end
end

# PIF's option list gives names 9/20 of the width and squeezes longer names
# (blurry text, e.g. "Paste settings code"). The randomizer's lists draw
# buttons across the whole row and give names 11/20 next to On/Off values.
class KifRandOptionWindow < Window_PokemonOption
  def drawItem(index, _count, rect)
    return super if index >= @options.length
    opt = @options[index]
    if opt.is_a?(ButtonOption)
      rect = drawCursor(index, rect)
      pbDrawShadowText(self.contents, rect.x, rect.y, rect.width, rect.height, opt.name,
                       @nameBaseColor, @nameShadowColor)
      return
    end
    return super unless opt.is_a?(EnumOption) && opt.values.length > 1
    rect = drawCursor(index, rect)
    namew = kif_name_width(rect.width)
    valw = rect.width - namew
    pbDrawShadowText(self.contents, rect.x, rect.y, namew, rect.height, opt.name,
                     @nameBaseColor, @nameShadowColor)
    widths = opt.values.map { |v| self.contents.text_size(v).width }
    gaps = opt.values.length - 1
    if widths.sum + gaps * 12 <= valw
      # Every value fits: spread them over the value column
      spacing = (valw - widths.sum) / gaps
      xpos = rect.x + namew
      opt.values.each_with_index do |v, i|
        sel = (i == self[index])
        pbDrawShadowText(self.contents, xpos, rect.y, widths[i] + 2, rect.height, v,
                         sel ? @selBaseColor : self.baseColor, sel ? @selShadowColor : self.shadowColor)
        xpos += widths[i] + spacing
      end
    else
      # Too many to fit: show the chosen one between arrows (Left/Right still cycle)
      v = opt.values[self[index]] || ""
      pbDrawShadowText(self.contents, rect.x + namew, rect.y, valw, rect.height,
                       "< #{v} >", @selBaseColor, @selShadowColor, 1)
    end
  end

  # The name column is as wide as the page's longest name (plus a gap), so
  # pages with short names leave more room for the values
  def kif_name_width(full)
    return @kif_namew if @kif_namew
    names = @options.select { |o| o.is_a?(EnumOption) }.map { |o| self.contents.text_size(o.name.sub(/ \*\z/, "") + " *").width }
    w = (names.max || 0) + 20
    @kif_namew = [[w, full * 3 / 10].max, full * 11 / 20].min
    return @kif_namew
  end
end

#-------------------------------------------------------------------------------
# Description box: text too long for its two lines scrolls slowly downwards
# like a car radio display, then starts over
#-------------------------------------------------------------------------------
module KifScrollText
  HOLD  = 1.5    # s shown still at the top and at the bottom
  SPEED = 24.0   # pixels per second (a line is 32)

  def self.now
    return Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end

  def setText(value)
    super
    @kif_t0 = KifScrollText.now
    self.oy = 0
  end

  # The game's window only draws the lines that fit; this one draws all of
  # them so they can scroll into view
  def refresh
    return super if self.letterbyletter
    self.contents = pbDoEnsureBitmap(self.contents, [@bitmapwidth, 1].max, [@bitmapheight + 8, 1].max)
    self.contents.font = @oldfont if @oldfont
    self.contents.clear
    (@fmtchars || []).each { |ch| drawSingleFormattedChar(self.contents, ch) }
    self.contents.font = @oldfont if @oldfont
  end

  def kif_scroll_update
    return if self.disposed? || !self.contents
    # Only text with more lines than the box shows scrolls (a line is 32px;
    # the few pixels of padding under the last line don't count)
    over = (@bitmapheight || 0) - (self.height - self.borderY)
    if over <= 8
      self.oy = 0 if self.oy != 0
      return
    end
    @kif_t0 ||= KifScrollText.now
    move = over / SPEED
    t = (KifScrollText.now - @kif_t0) % (HOLD * 2 + move)
    y = (t < HOLD) ? 0 : [((t - HOLD) * SPEED).floor, over + 4].min
    self.oy = y if self.oy != y
  end
end

module KifRandWindowMixin
  # included (not prepended), so ModuleGate can't switch it: with the
  # Randomizer Off, PIF's screen gets its own window back
  def kif_rand_on?; return !defined?(KIF::Modules) || KIF::Modules.active?("C-RAND-01_Randomizer"); end

  def pbUpdate
    return super unless kif_rand_on?
    super
    tb = @sprites && @sprites["textbox"]
    tb.kif_scroll_update if tb.respond_to?(:kif_scroll_update)
  end

  def initOptionsWindow
    return super unless kif_rand_on?
    tb = @sprites["textbox"]
    if tb.is_a?(Window_AdvancedTextPokemon) && !tb.is_a?(KifScrollText)
      tb.extend(KifScrollText)
      tb.text = tb.text
    end
    width = Settings::SCREEN_WIDTH
    # without PIF's "+ 32" (SCOPE-02 OptionScreens): the last row sat under the description
    height = Graphics.height - @sprites["title"].height - @sprites["textbox"].height
    win = KifRandOptionWindow.new(@PokemonOptions, 0, @sprites["title"].height, width, height)
    win.viewport = @viewport
    win.visible = true
    return win
  end
end

class KifRandPageScene < PokemonOption_Scene
  include KifRandWindowMixin

  def initialize(title, desc, colors, builder)
    super()
    @kif_title = title
    @kif_desc = desc
    @kif_colors = colors
    @kif_builder = builder
  end

  def initUIElements
    super
    @sprites["title"].text = @kif_title
  end

  def getDefaultDescription
    return @kif_desc
  end

  def pbStartScene(inloadscreen = false)
    super
    if @kif_colors
      @sprites["option"].nameBaseColor = @kif_colors[0]
      @sprites["option"].nameShadowColor = @kif_colors[1]
    else
      @sprites["option"].nameBaseColor = MessageConfig::BLUE_TEXT_MAIN_COLOR
      @sprites["option"].nameShadowColor = MessageConfig::BLUE_TEXT_SHADOW_COLOR
    end
    @sprites["option"].refresh
    KIF::Rand.page_stack << self
  end

  def pbGetOptions(inloadscreen = false)
    return @kif_builder.call
  end

  # The window keeps each row's value and writes them all back on closing:
  # after a button changed settings behind it, read them again
  def kif_reload_values
    for i in 0...@PokemonOptions.length
      @sprites["option"].setValueNoRefresh(i, @PokemonOptions[i].get || 0)
    end
    @sprites["option"].refresh
  end

  def pbEndScene
    KIF::Rand.page_stack.delete(self)
    super
    KIF::Rand.sync_masters
  end
end

class RandomizerOptionsScene < PokemonOption_Scene
  include KifRandWindowMixin

  def initialize
    super
    $game_switches[SWITCH_RANDOMIZED_AT_LEAST_ONCE] = true
    KIF::Rand.seed
  end

  def initUIElements
    super
    @sprites["title"].text = _INTL("Randomizer")
  end

  def getDefaultDescription
    return _INTL("Same seed + same settings = the same game.")
  end

  def pbStartScene(inloadscreen = false)
    super
    @sprites["option"].nameBaseColor = MessageConfig::BLUE_TEXT_MAIN_COLOR
    @sprites["option"].nameShadowColor = MessageConfig::BLUE_TEXT_SHADOW_COLOR
    @sprites["option"].refresh
    @sprites["textbox"].text = getDefaultDescription
  end

  def kif_refresh
    @sprites["option"].refresh if @sprites && @sprites["option"]
  end

  def pbGetOptions(inloadscreen = false)
    r = KIF::Rand
    options = []
    options << r::DynButton.new(proc { r.mark(:__seed, _INTL("Seed: {1}", r.format_seed)) },
                                proc { r.seed_menu; kif_refresh },
                                _INTL("Same seed + same settings = the same game."))
    options << ButtonOption.new(_INTL("Presets & sharing"), proc { r.page_presets; kif_refresh },
                                _INTL("Copy, paste, save or load settings."))
    options << EnumOption.new(_INTL("Spoiler log"), [_INTL("Off"), _INTL("On")],
                              proc { r.log_on? ? 1 : 0 },
                              proc { |v| r.data[:log] = (v == 1) },
                              [_INTL("No spoiler log is written."),
                               _INTL("Writes \"Randomizer Log - <seed>.txt\" in the {1} folder.", KIF::Rand.log_dir)])
    options << ButtonOption.new(_INTL("View spoiler log"), proc { r.view_log },
                                _INTL("Shows everything that was randomized (asks first)."))
    [[:pokemon, _INTL("Pokémon"), _INTL("Wild encounters, starters, statics, gifts and trades.")],
     [:trainers, _INTL("Trainers"), _INTL("Trainer teams, class themes and team size.")],
     [:gyms, _INTL("Gyms"), _INTL("Gym trainers, leaders and gym types.")],
     [:items, _INTL("Items"), _INTL("Found, given and shop items, TMs.")],
     [:data, _INTL("Pokémon data"), _INTL("Types, moves, abilities and base stats.")],
     [:evolutions, _INTL("Evolutions"), _INTL("What each Pokémon evolves into.")],
     [:exclusions, _INTL("Exclusions"), _INTL("Pokémon, moves and abilities never picked.")]].each do |page, label, desc|
      options << r::DynButton.new(proc { "#{label} (#{r.page_state(page)})" },
                                  proc { r.send("page_#{page}"); kif_refresh }, desc)
    end
    unless $game_switches[SWITCH_DURING_INTRO]
      options << r::DynButton.new(proc {
        n = r.respond_to?(:changed_keys) ? r.changed_keys.length : 0
        n > 0 ? _INTL("Randomize now ({1} changed *)", n) : _INTL("Randomize now")
      }, proc {
        if pbConfirmMessage(_INTL("Randomize with seed {1}? Your current randomized Pokémon, trainers and items are replaced. Your party and boxes stay.", r.format_seed))
          r.randomize_now
          pbMessage(_INTL("Done!"))
          kif_refresh
        end
      }, _INTL("Settings only take effect when you randomize. Changed ones are marked *."))
    end
    return options
  end

  def pbEndScene
    super
    KIF::Rand.sync_masters
    if $game_switches[SWITCH_DURING_INTRO]
      # The intro's events shuffle the Pokédex/trainers next; the Pokémon data
      # is made first so those shuffles see the new base stats
      if KIF::Rand.data_on?
        KIF::Rand.randomize_data
        KIF::Rand.write_log   # the intro shuffles rewrite it if they run
      end
      KIF::Rand.screen_closed!   # after the data: the 5 s prompt window starts when the intro resumes
    end
  end
end

#-------------------------------------------------------------------------------
# Options > Modules > Randomizer settings: the Randomizer button (randomized
# saves only; the builder lives in this folder, so it lands in that module)
#-------------------------------------------------------------------------------
KIF::Options.add(:challenges, :save) {
  next nil unless KIF::Rand.available?
  ButtonOption.new(_INTL("Randomizer"), proc {
    pbFadeOutIn {
      PokemonOptionScreen.new(RandomizerOptionsScene.new).pbStartScreen
    }
  }, _INTL("Seed, presets, spoiler log and every randomizer setting."))
}
