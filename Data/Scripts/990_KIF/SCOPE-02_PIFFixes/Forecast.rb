#===============================================================================
# SCOPE-02 - PIF fix: Forecast changes Castform with the weather
# PIF 6.9 keeps Castform's weather forms as their own species (CASTFORM_SUNNY,
# _RAINY, _SNOWY), but Forecast (011_Battle/001_Battler/003_Battler_ChangeSelf.rb
# :182) only looks for :CASTFORM and changes a form number those species don't
# have, so no Castform ever changed. This swaps the species in battle (fusions:
# only the Castform half), keeps ability, HP and stats, and puts the species
# back when the battle ends. Always on (a bug fix). Date: 2026-12-14.
#===============================================================================
module KIFForecast
  FORMS = [:CASTFORM, :CASTFORM_SUNNY, :CASTFORM_RAINY, :CASTFORM_SNOWY]

  def self.form_for(weather)
    case weather
    when :Sun, :HarshSun   then :CASTFORM_SUNNY
    when :Rain, :HeavyRain then :CASTFORM_RAINY
    when :Hail             then :CASTFORM_SNOWY
    else                        :CASTFORM
    end
  end

  # Puts back the species a Pokemon had before Forecast changed it.
  def self.restore(pkmn)
    return if !pkmn || !pkmn.instance_variable_defined?(:@kif_forecast_from)
    pkmn.species = pkmn.instance_variable_get(:@kif_forecast_from)
    pkmn.remove_instance_variable(:@kif_forecast_from)
    pkmn.calc_stats
  end

  module Battler
    def pbCheckFormOnWeatherChange
      super
      kif_forecast
    end

    def kif_forecast
      return if fainted? || @effects[PBEffects::Transform] || !@pokemon
      cur = KIFForecast::FORMS.find { |s| @pokemon.isFusionOf(s) }
      return if !cur
      changed = @pokemon.instance_variable_defined?(:@kif_forecast_from)
      return if !changed && !hasActiveAbility?(:FORECAST)
      want = hasActiveAbility?(:FORECAST) ? KIFForecast.form_for(@battle.pbWeather) : nil
      return if want == cur
      @battle.pbShowAbilitySplash(self, true) if want
      @battle.pbHideAbilitySplash(self) if want
      oldDmg = @totalhp - @hp
      @pokemon.instance_variable_set(:@kif_forecast_from, @pokemon.species) if !changed
      if want
        @pokemon.isFusion? ? replaceFusionSpecies(@pokemon, cur, want) : (@pokemon.species = want)
      else
        KIFForecast.restore(@pokemon)
      end
      pbUpdate(false)
      @hp = @totalhp - oldDmg
      @type1 = @pokemon.type1
      @type2 = @pokemon.type2
      @battle.scene.pbChangePokemon(self, @pokemon)
      @battle.scene.pbRefreshOne(@index)
      @battle.pbDisplay(_INTL("{1} transformed!", pbThis))
      @battle.pbSetSeen(self)
    end
  end
end

PokeBattle_Battler.prepend(KIFForecast::Battler) unless PokeBattle_Battler < KIFForecast::Battler

# pbEndOfBattle is aliased by other KIF files, so this one aliases too (no prepend).
class PokeBattle_Battle
  alias kif_forecast_pbEndOfBattle pbEndOfBattle unless method_defined?(:kif_forecast_pbEndOfBattle)
  def pbEndOfBattle
    [pbParty(0), pbParty(1)].each { |pt| (pt || []).each { |pk| KIFForecast.restore(pk) } }
    kif_forecast_pbEndOfBattle
  end
end
