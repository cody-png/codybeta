#===============================================================================
# F-FUSION-04 – Fusion builder: chosen fusion types (2026-12-01)
#
# When the player fuses, the Types screen (002_TypesScreen.rb) lets Type 1 and
# Type 2 be picked from both parents' types. The pick is kept per Pokémon as
# plain data, @kif_fusion_types:
#   [[:head, 1], [:body, 2]]   head's type 1, body's type 2
#   [[:body, 2], nil]          one type (Type 2 "None")
#   [[:head, 1], [:head, 1]]   the same type twice: doubled
# Each entry names a half and a slot, never a type, so the types follow
# evolution of either half (they are read from the fused species' current
# head and body, Mega halves included). Unfusing clears it.
#
# A Pokémon without it (every NPC/trainer fusion, every save made before this)
# keeps PIF's typing. The pick wins over Dominant Fusion Types, the
# Normal/Flying rule and Type Override (Type Override steps aside while a pick is stored).
#
# Doubled typing: effectiveness against the doubled type counts twice
# (x2 -> x4, x0.5 -> x0.25, immune stays immune) and its STAB bonus is doubled:
# x2 instead of x1.5, and x3 instead of x2 with Adaptability (decided 2026-12-01).
# Battle damage, Stealth Rock, the AI's damage
# guess and Battle Info's hints (they use pbCalcTypeMod) all see it. While
# the battler's types are changed in battle (Soak, Transform, Roost...) it is
# not doubled. The Summary and the Pokédex entry of the Pokémon show two chips.
#===============================================================================
module KIF
  module FusionBuilder
    HALVES = [:head, :body]

    # A stored pick from anywhere (save, export file, another game): the
    # cleaned [ref1, ref2] or nil
    def self.sanitize(v)
      return nil unless v.is_a?(Array) && v.length == 2
      refs = v.map { |r| clean_ref(r) }
      return nil if refs[0].nil? || (v[1] && refs[1].nil?)
      return refs
    end

    def self.clean_ref(r)
      return nil unless r.is_a?(Array) && r.length == 2
      half = r[0].is_a?(String) ? r[0].to_sym : r[0]
      return nil unless HALVES.include?(half) && [1, 2].include?(r[1])
      return [half, r[1]]
    end

    # The type a ref points at in this fused species
    def self.resolve(sd, ref)
      half = (ref[0] == :head) ? sd.head_pokemon : sd.body_pokemon
      return nil unless half
      t = (ref[1] == 2) ? (half.type2 || half.type1) : half.type1
      return GameData::Type.exists?(t) ? t : nil
    rescue StandardError
      return nil
    end

    # [type1, type2, doubled?] for a pick on a fused species, or nil
    def self.types_for(sd, refs)
      return nil unless refs.is_a?(Array) && refs[0]
      return nil unless sd.is_a?(GameData::FusedSpecies) && sd.head_pokemon && sd.body_pokemon
      t1 = resolve(sd, refs[0])
      return nil unless t1
      t2 = refs[1] ? resolve(sd, refs[1]) : nil
      return [t1, t2 || t1, refs[1] == refs[0]]
    end

    # Effectiveness factor (Effectiveness::NORMAL_EFFECTIVE_ONE = neutral)
    # applied once more for the doubled type, on PIF's 8-based scale
    def self.times(ret, m)
      v = ret * m
      return (v.is_a?(Integer) && v.even?) ? v / 2 : v / 2.0
    end

    # Doubled typing doubles the STAB bonus: +50% -> +100% (x1.5 -> x2), and
    # with Adaptability +100% -> +200% (x2 -> x3). Applied on top of PIF's STAB.
    def self.stab_boost(user)
      return user.hasActiveAbility?(:ADAPTABILITY) ? 3 / 2.0 : 2 / 1.5
    end

    # The battler whose entry hazards are being worked out (Stealth Rock
    # uses Effectiveness.calculate directly)
    @entering = nil
    @dex_types = nil   # [species, pair] while its Pokédex entry draws
    class << self
      attr_accessor :entering, :dex_types
    end
  end
end

class Pokemon
  def kif_fusion_types; return @kif_fusion_types; end

  def kif_fusion_types=(value)
    @kif_fusion_types = value.nil? ? nil : KIF::FusionBuilder.sanitize(value)
  end

  # [type1, type2, doubled?] from the player's pick, or nil (PIF's typing)
  def kif_fusion_pair
    return nil unless @kif_fusion_types
    return KIF::FusionBuilder.types_for(species_data, @kif_fusion_types)
  end

  def kif_doubled_type
    p = kif_fusion_pair
    return (p && p[2]) ? p[0] : nil
  end

  # Guarded aliases, not prepends: other KIF layers and mods alias these
  # methods too (kit 294/351). Type Override (F-POKE-08) loads after this and
  # steps aside while a pick is stored.
  alias kif_fb_type1 type1 unless method_defined?(:kif_fb_type1)
  alias kif_fb_type2 type2 unless method_defined?(:kif_fb_type2)
  alias kif_fb_types types unless method_defined?(:kif_fb_types)
  alias kif_fb_species_set species= unless method_defined?(:kif_fb_species_set)

  def type1
    p = kif_fusion_pair
    return p ? p[0] : kif_fb_type1
  end

  def type2
    p = kif_fusion_pair
    return p ? p[1] : kif_fb_type2
  end

  def types
    p = kif_fusion_pair
    return kif_fb_types unless p
    return (p[1] != p[0]) ? [p[0], p[1]] : [p[0]]
  end

  # DNA Reversers / Infinite Reversers swap head and body: the picked types
  # stay the same, so the refs swap too. (Evolution changes one half only.)
  def species=(value)
    old = (@kif_fusion_types && GameData::Species.get(@species)) rescue nil
    ret = kif_fb_species_set(value)
    if old.is_a?(GameData::FusedSpecies) && @kif_fusion_types
      cur = GameData::Species.get(@species) rescue nil
      if cur.is_a?(GameData::FusedSpecies) && cur.id != old.id &&
         cur.head_pokemon.id == old.body_pokemon.id && cur.body_pokemon.id == old.head_pokemon.id
        swap = { :head => :body, :body => :head }
        @kif_fusion_types = @kif_fusion_types.map { |r| r && [swap[r[0]], r[1]] }
      end
    end
    return ret
  end
end

#-------------------------------------------------------------------------------
# Battle
#-------------------------------------------------------------------------------
class PokeBattle_Battler
  # The doubled type while it still counts, or nil
  def kif_doubled_type
    return nil if @kif_fb_changed || @effects[PBEffects::Transform]
    t = @pokemon.respond_to?(:kif_doubled_type) ? @pokemon.kif_doubled_type : nil
    return nil unless t && @type1 == t && @type2 == t
    return pbTypes(true).include?(t) ? t : nil
  end

  alias kif_fb_pbInitPokemon pbInitPokemon unless method_defined?(:kif_fb_pbInitPokemon)
  alias kif_fb_pbChangeTypes pbChangeTypes unless method_defined?(:kif_fb_pbChangeTypes)

  def pbInitPokemon(*args)
    @kif_fb_changed = nil
    return kif_fb_pbInitPokemon(*args)
  end

  # Soak, Conversion, Reflect Type...: no longer the typing that was built
  def pbChangeTypes(*args)
    @kif_fb_changed = true
    return kif_fb_pbChangeTypes(*args)
  end
end

module KIF
  module FusionBuilder
    # A type multiplier with the doubled type counted once more
    def self.type_mod(ret, owner, moveType, user, target)
      return ret if !moveType || moveType == :SHADOW || !ret || ret == 0
      t = target.respond_to?(:kif_doubled_type) ? target.kif_doubled_type : nil
      return ret unless t
      return times(ret, owner.pbCalcTypeModSingle(moveType, t, user, target))
    end
  end
end

# Moves (battle damage, Battle Info hints)
class PokeBattle_Move
  alias kif_fb_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kif_fb_pbCalcTypeMod)
  alias kif_fb_pbCalcDamageMultipliers pbCalcDamageMultipliers unless method_defined?(:kif_fb_pbCalcDamageMultipliers)

  def pbCalcTypeMod(moveType, user, target)
    return KIF::FusionBuilder.type_mod(kif_fb_pbCalcTypeMod(moveType, user, target), self, moveType, user, target)
  end

  def pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    ret = kif_fb_pbCalcDamageMultipliers(user, target, numTargets, type, baseDmg, multipliers)
    if type && user.respond_to?(:kif_doubled_type) && user.kif_doubled_type == type
      multipliers[:final_damage_multiplier] *= KIF::FusionBuilder.stab_boost(user)
    end
    return ret
  end
end

class PokeBattle_AI
  alias kif_fb_pbCalcTypeMod pbCalcTypeMod unless method_defined?(:kif_fb_pbCalcTypeMod)
  alias kif_fb_pbRoughDamage pbRoughDamage unless method_defined?(:kif_fb_pbRoughDamage)

  def pbCalcTypeMod(moveType, user, target)
    return KIF::FusionBuilder.type_mod(kif_fb_pbCalcTypeMod(moveType, user, target), self, moveType, user, target)
  end

  def pbRoughDamage(move, user, target, skill, *args)
    ret = kif_fb_pbRoughDamage(move, user, target, skill, *args)
    return ret if !ret.is_a?(Numeric) || ret <= 0 || move.is_a?(PokeBattle_FixedDamageMove)
    return ret if skill < PBTrainerAI.mediumSkill   # the AI's STAB needs medium skill
    t = user.respond_to?(:kif_doubled_type) ? user.kif_doubled_type : nil
    return ret unless t && pbRoughType(move, user, skill) == t
    return (ret * KIF::FusionBuilder.stab_boost(user)).floor
  end
end

# Stealth Rock reads Effectiveness.calculate with the battler's types
class PokeBattle_Battle
  alias kif_fb_pbOnActiveOne pbOnActiveOne unless method_defined?(:kif_fb_pbOnActiveOne)

  def pbOnActiveOne(battler, *args)
    old = KIF::FusionBuilder.entering
    KIF::FusionBuilder.entering = battler
    begin
      return kif_fb_pbOnActiveOne(battler, *args)
    ensure
      KIF::FusionBuilder.entering = old
    end
  end
end

module Effectiveness
  class << self
    alias kif_fb_calculate calculate unless method_defined?(:kif_fb_calculate)

    def calculate(attack_type, defend_type1, defend_type2 = nil, defend_type3 = nil)
      ret = kif_fb_calculate(attack_type, defend_type1, defend_type2, defend_type3)
      b = KIF::FusionBuilder.entering
      return ret unless b && ret != 0
      t = b.kif_doubled_type rescue nil
      return ret unless t && [defend_type1, defend_type2, defend_type3].compact == b.pbTypes(true)
      return KIF::FusionBuilder.times(ret, calculate_one(attack_type, t))
    end
  end
end

#-------------------------------------------------------------------------------
# Unfusing: the parts are plain Pokémon again
#-------------------------------------------------------------------------------
alias kif_fb_unfuseCore unfuseCore unless Object.method_defined?(:kif_fb_unfuseCore) || Object.private_method_defined?(:kif_fb_unfuseCore)

def unfuseCore(fused_pokemon)
  ret = kif_fb_unfuseCore(fused_pokemon)
  # only the parts: with a full party PIF can still cancel and keep the fusion
  ret.each { |p| p.kif_fusion_types = nil if p.is_a?(Pokemon) } if ret.is_a?(Array)   # other layers may return a Symbol
  return ret
end

#-------------------------------------------------------------------------------
# Summary and Pokédex entry: the picked types, two chips when doubled
#-------------------------------------------------------------------------------
KIF.guard_base("016_UI/006_UI_Summary.rb", 1984114982, "PokemonSummary_Scene type chips (F-FUSION-04 001_Typing.rb)")
KIF.guard_base("016_UI/Pokedex/004_UI_Pokedex_Entry.rb", 2078630065, "PokemonPokedexInfo_Scene#drawPageInfo type chips (F-FUSION-04 001_Typing.rb)")

class PokemonSummary_Scene
  module KIFFusionBuilderChips
    # PIF draws one chip centred when type1 == type2
    def kif_fb_double_chips(single_x, x1, x2, y)
      t = @pokemon && !@pokemon.egg? && @pokemon.respond_to?(:kif_doubled_type) && @pokemon.kif_doubled_type
      return unless t && @sprites && @sprites["overlay"] && @typebitmap
      ov = @sprites["overlay"].bitmap
      # KIF-ER adds types from abilities (Half Drake: Dragon) and redraws the
      # row with them: draw the whole row again, doubled type twice, all of
      # them narrower when they don't fit (as KIF-ER does)
      extra = (single_x == 402 && defined?(KIFER::AbilityTypes)) ? (KIFER::AbilityTypes.for_pokemon(@pokemon) rescue []) : []
      unless extra.empty?
        types = [t, t] + extra
        left, right, gap = 296, 506, 2
        w = [64, (right - left - gap * (types.length - 1)) / types.length].min
        ov.clear_rect(left, y, right - left, 28)
        x = right - types.length * w - (types.length - 1) * gap
        cw = [(2 * w / 64.0).round, 1].max
        types.each do |ty|
          ov.stretch_blt(Rect.new(x, y, w, 28), @typebitmap.bitmap, Rect.new(0, GameData::Type.get(ty).id_number * 28, 64, 28))
          [[x, y], [x + w - cw, y], [x, y + 26], [x + w - cw, y + 26]].each { |cx, cy| ov.clear_rect(cx, cy, cw, 2) }
          x += w + gap
        end
        return
      end
      rect = Rect.new(0, GameData::Type.get(t).id_number * 28, 64, 28)
      ov.clear_rect(single_x, y, 64, 28)
      ov.blt(x1, y, @typebitmap.bitmap, rect)
      ov.blt(x2, y, @typebitmap.bitmap, rect)
    rescue StandardError => e
      KIF.log("Fusion builder: Summary chips failed (#{e.class}: #{e.message})")
    end

    def drawPageOne(*args)
      ret = super
      kif_fb_double_chips(402, 370, 436, 114)
      return ret
    end

    def drawPageFourSelecting(*args)
      ret = super
      kif_fb_double_chips(130, 96, 166, 78)
      return ret
    end
  end
  prepend KIFFusionBuilderChips
end

class PokemonPokedexInfo_Scene
  module KIFFusionBuilderDex
    # The entry draws the species' types: while it draws this Pokémon's own
    # entry, the species reads as the picked types
    def drawPageInfo(*args)
      p = @pokemon && @pokemon.respond_to?(:kif_fusion_pair) && @pokemon.kif_fusion_pair
      p = nil unless p && @species == @pokemon.species
      old = KIF::FusionBuilder.dex_types
      KIF::FusionBuilder.dex_types = p ? [@species, p] : nil
      begin
        ret = super
      ensure
        KIF::FusionBuilder.dex_types = old
      end
      begin
        if p && p[2] && $Trainer.owned?(@species) && @typebitmap
          @sprites["overlay"].bitmap.blt(400, 120, @typebitmap.bitmap,
                                         Rect.new(0, GameData::Type.get(p[0]).id_number * 32, 96, 32))
        end
      rescue StandardError => e
        KIF.log("Fusion builder: Pokedex chips failed (#{e.class}: #{e.message})")
      end
      return ret
    end
  end
  prepend KIFFusionBuilderDex
end

module GameData
  class Species
    class << self
      alias kif_fb_get_species_form get_species_form unless method_defined?(:kif_fb_get_species_form)

      def get_species_form(species, *args)
        ret = kif_fb_get_species_form(species, *args)
        d = KIF::FusionBuilder.dex_types
        return ret unless d && ret && ret.species == d[0]
        t1, t2 = d[1][0], d[1][1]
        ret = ret.clone
        ret.define_singleton_method(:type1) { t1 }   # FusedSpecies#type1 may be Dominant Fusion Types'
        ret.define_singleton_method(:type2) { t2 }
        return ret
      end
    end
  end
end
