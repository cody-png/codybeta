#===============================================================================
# F-FUSION-04 – Change a fusion's types at any time (2026-12-08)
#
# Summary > menu > "Types" (the player's fused Pokémon, outside battle) opens
# the Types screen for that fusion: head and body stay as they are, Type 1
# and Type 2 start at its current typing. C keeps the new pick, X the old.
# Free, any number of times. Nothing else changes (IVs, EVs, moves, ability).
#===============================================================================
module KIF
  module FusionBuilder
    # A fusion of two regular Pokémon, outside battle
    def self.repick_ok?(pkmn)
      return false unless pkmn.is_a?(Pokemon) && !pkmn.egg?
      return false if $game_temp && $game_temp.in_battle   # battlers keep the types they entered with
      return false if defined?(KIF::Modules) && !KIF::Modules.active?("F-FUSION-04_FusionBuilder")
      sd = pkmn.species_data
      return false unless sd.is_a?(GameData::FusedSpecies) && sd.head_pokemon && sd.body_pokemon
      return sd.head_pokemon.id_number <= NB_POKEMON && sd.body_pokemon.id_number <= NB_POKEMON
    end

    # The Types screen for a Pokémon that is already fused
    class RepickScreen < TypesScreen
      def initialize(fused)
        @fused = fused
        sd = fused.species_data
        @dexnum = sd.id_number
        halves = [sd.head_pokemon, sd.body_pokemon].map do |h|
          c = fused.clone
          c.kif_fusion_types = nil
          c.species = h.id
          c
        end
        @pair = halves   # side 0: head, then body
        @ss = false
        @level = fused.level
        @pool = KIF::FusionBuilder.pool(*halves)
        @side = 0
        @picks = current_picks
        @row = 1
        @page = 0
      end

      def dex; return @dexnum; end

      # Its typing now, as picks
      def current_picks
        find = proc { |t| p = @pool.find { |x| x[0] == t }; p && [p[1], p[2]] }
        a = find.call(@fused.type1) || [@pool[0][1], @pool[0][2]]
        return [a, a] if @fused.kif_doubled_type
        t2 = @fused.type2
        return [a, (t2 && t2 != @fused.type1) ? find.call(t2) : nil]
      end

      # Head and body stay: only the two type rows
      def move_row(dir = 1)
        @row = (@row == 1) ? 2 : 1
      end

      # Both halves are copies of the fusion (same personalID): tell them
      # apart by object, not by FusionBuilder.same?
      def refs_of(picks)
        return picks.map { |p| p && [p[0].equal?(body) ? :body : :head, p[1]] }
      end

      def ghost
        g = @fused.clone
        g.kif_fusion_types = refs_of(@picks)
        return g
      end

      def result; return true; end

      # One screen, not step 1 of 3; the Head/Body row has no arrows
      def draw
        super
        o = @ov.bitmap
        o.clear_rect(0, 0, 512, 34)   # the old title's shadow reaches below the bar
        o.fill_rect(0, 0, 512, 30, fs::HINT_BG)
        pbSetSystemFont(o)
        pbDrawTextPositions(o, [[_INTL("Types"), 12, 2, 0, fs::WHITE, fs::GREY]])
        y = ROW_Y[0]
        o.fill_rect(260, y + 4, 22, ROW_H - 8, fs::PANEL)
        o.fill_rect(472, y + 4, 20, ROW_H - 8, fs::PANEL)
      end
    end

    # Opens the screen; true when a new pick was stored
    def self.repick(pkmn)
      s = RepickScreen.new(pkmn)
      ret = s.run
      return false unless ret
      refs = s.refs_of(ret[0])
      old = pkmn.kif_fusion_types
      pkmn.kif_fusion_types = nil
      pif = [pkmn.type1, pkmn.type2]
      t = types_for(pkmn.species_data, refs)
      # PIF's own typing is not stored, so it keeps following PIF's rules
      pkmn.kif_fusion_types = (t && !t[2] && [t[0], t[1]] == pif) ? nil : refs
      return pkmn.kif_fusion_types != old
    end
  end
end

#-------------------------------------------------------------------------------
# Summary: "Types" in the menu (before "Mark"). PIF's pbOptions builds its list
# inline, so the entry is slotted into the pbShowCommands call it makes.
#-------------------------------------------------------------------------------
class PokemonSummary_Scene
  alias kif_fb_rp_pbOptions pbOptions unless method_defined?(:kif_fb_rp_pbOptions)
  alias kif_fb_rp_pbShowCommands pbShowCommands unless method_defined?(:kif_fb_rp_pbShowCommands)

  def pbOptions(*args)
    @kif_fb_rp = :menu
    ret = kif_fb_rp_pbOptions(*args)
    changed = (@kif_fb_rp == :changed)
    @kif_fb_rp = nil
    return ret || changed
  end

  def pbShowCommands(commands, *args)
    menu = (@kif_fb_rp == :menu)
    @kif_fb_rp = nil
    return kif_fb_rp_pbShowCommands(commands, *args) unless menu && commands.length >= 2 &&
                                                            KIF::FusionBuilder.repick_ok?(@pokemon)
    at = commands.length - 2   # before Mark (Cancel is last)
    list = commands.dup.insert(at, _INTL("Types"))
    cmd = kif_fb_rp_pbShowCommands(list, *args)
    return cmd if cmd.nil? || cmd < at
    return cmd - 1 if cmd > at
    begin
      @kif_fb_rp = :changed if KIF::FusionBuilder.repick(@pokemon)
    rescue StandardError => e
      KIF.log("Fusion builder: Types from the Summary failed: #{e.class}: #{e.message}")
    end
    return -1   # PIF's menu does nothing more
  end
end
