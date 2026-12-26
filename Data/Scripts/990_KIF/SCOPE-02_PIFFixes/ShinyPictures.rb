#===============================================================================
# SCOPE-02 – PIF fix: shiny fusions keep their own sprite (2026-12-25)
# AnimatedBitmap#shiftAllColors saved the coloured sprite as
# Graphics/Battlers/Shiny/<head>.<body>/... , a name without the sprite's
# letter. From then on every sprite of that shiny fusion was replaced by that
# one picture: on the Pokedex's Sprites page, in the Summary and in battle.
# Here it is worked out from the sprite itself (fast since F-SHINY-01) and only
# remembered for the session, by the picture's content. The saved files are not
# read any more. An engine that can't read a picture's pixels in one go would
# need seconds for every draw, so it keeps PIF's way.
#===============================================================================
KIF.guard_base("052_InfiniteFusion/ImprovedShinies/Shinies_AnimatedBitmap.rb", 4186433640, "AnimatedBitmap#shiftAllColors")

class AnimatedBitmap
  alias kif_sp_shiftAllColors shiftAllColors unless method_defined?(:kif_sp_shiftAllColors)
  def shiftAllColors(dex_number, bodyShiny, headShiny)
    return kif_sp_shiftAllColors(dex_number, bodyShiny, headShiny) if !bitmap.respond_to?(:raw_data)
    ids = [dex_number]
    if isFusion(dex_number)
      return if !bodyShiny && !headShiny
      body_id = getBodyID(dex_number)
      ids = [body_id, getHeadID(dex_number, body_id)]
    end
    shiny = KIF::Shiny if defined?(KIF::Shiny)
    id = shiny && shiny.content_id(bitmap)
    key = id && ["pif", id, bitmap.width, bitmap.height, dex_number, bodyShiny ? 1 : 0, headShiny ? 1 : 0].join("_")
    if key && (hit = shiny.cache_get(key))
      return self.bitmap = hit
    end
    self.bitmap = shiny.copy_bitmap(bitmap) if shiny   # the loaded one is shared (RPG::Cache)
    offset = ids.map { |i| SHINY_COLOR_OFFSETS[i] }.compact.max_by { |o| o.keys.count }
    if offset
      custom = false   # all of a species' palettes are applied at once
      offset.each do |version, value|
        if !value.is_a?(String)
          shiftColors(GameData::Species.calculateShinyHueOffset(dex_number, bodyShiny, headShiny, version))
        elsif !custom
          custom = true
          shiftCustomColors(GameData::Species.calculateCustomShinyHueOffset(dex_number, bodyShiny, headShiny))
        end
      end
    else
      shiftColors(GameData::Species.calculateShinyHueOffset(dex_number, bodyShiny, headShiny))
    end
    shiny.cache_put(key, bitmap, false) if key
  end
end
