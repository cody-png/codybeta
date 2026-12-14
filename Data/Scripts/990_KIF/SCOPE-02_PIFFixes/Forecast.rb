#===============================================================================
# SCOPE-02 - PIF fix: Forecast changes Castform with the weather
# PIF 6.9 keeps Castform's weather forms as their own species (CASTFORM_SUNNY,
# _RAINY, _SNOWY), but Forecast (011_Battle/001_Battler/003_Battler_ChangeSelf.rb
# :182) only looks for :CASTFORM and changes a form number those species don't
# have, so no Castform ever changed. This swaps the species in battle (fusions:
# only the Castform half) and keeps ability, HP and stats. The form it ends the
# battle in stays (player request, 2026-12-14): a battle with no weather gives
# the Normal Form back, and a fusion without Forecast keeps its form.
# Always on (a bug fix). Date: 2026-12-14.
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

  module Battler
    def pbCheckFormOnWeatherChange
      super
      kif_forecast
    end

    def kif_forecast
      return if fainted? || @effects[PBEffects::Transform] || !@pokemon
      return if !hasActiveAbility?(:FORECAST)
      cur = KIFForecast::FORMS.find { |s| @pokemon.isFusionOf(s) }
      want = KIFForecast.form_for(@battle.pbWeather)
      return if !cur || want == cur
      @battle.pbShowAbilitySplash(self, true)
      @battle.pbHideAbilitySplash(self)
      oldDmg = @totalhp - @hp
      @pokemon.isFusion? ? replaceFusionSpecies(@pokemon, cur, want) : (@pokemon.species = want)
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
