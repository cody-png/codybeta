#===============================================================================
# SCOPE-02 – PIF fix: shiny fusions keep their own sprite (2026-12-25)
# AnimatedBitmap#shiftAllColors saved the coloured sprite as
# Graphics/Battlers/Shiny/<head>.<body>/... , a name without the sprite's
# letter. From then on every sprite of that shiny fusion was replaced by that
# one picture: on the Pokedex's Sprites page, in the Summary and in battle.
# Here it is worked out from the sprite itself (fast since F-SHINY-01) and only
# remembered for the session, by the picture's content. The saved files are not
# read any more.
#===============================================================================
KIF.guard_base("052_InfiniteFusion/ImprovedShinies/Shinies_AnimatedBitmap.rb", 4186433640, "AnimatedBitmap#shiftAllColors")

class AnimatedBitmap
  def shiftAllColors(dex_number, bodyShiny, headShiny)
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
