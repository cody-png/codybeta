#===============================================================================
# C-UI-03 – Map Transitions & Void Border Polish
#   1. Smooth map-by-map day/night tone transitions:
#      - Connected outdoor maps that share a map connection with an outdoor map
#        (and are not dark/cave maps) inherit outdoor shading consistency so
#        stepping 1 tile across a route/town boundary never snaps brightness.
#      - Any remaining tone change between adjacent maps blends smoothly over
#        ~0.5 seconds instead of snapping in a single frame.
#   2. Seamless outdoor void-edge border fill:
#      - On outdoor maps (non-dark), any tile cell outside all loaded maps
#        (e.g. uneven connected map corners, Far Map Zoom, or Widescreen edges)
#        repeats the map's own outer 2x2 border pattern instead of showing a
#        jagged black void. Indoor and cave maps keep their black borders.
#===============================================================================
module KIF
  module MapPolish
    LERP_SPEED = 4.5   # tone blend speed per second (~0.45s full transition)
    @outdoor_cache = {}

    def self.outdoor_map?(map_id)
      return false unless map_id
      return @outdoor_cache[map_id] if @outdoor_cache.key?(map_id)
      md = GameData::MapMetadata.try_get(map_id)
      if md && md.outdoor_map
        return @outdoor_cache[map_id] = true
      end
      # If directly connected to an outdoor map and not a dark/cave map, treat as outdoor
      if (!md || !md.dark_map) && defined?(MapFactoryHelper) && MapFactoryHelper.respond_to?(:getMapConnections)
        conns = (MapFactoryHelper.getMapConnections[map_id] || []) rescue []
        if !conns.empty?
          has_outdoor_neighbor = conns.any? do |c|
            other = (c[0] == map_id) ? c[3] : c[0]
            om = GameData::MapMetadata.try_get(other)
            om && om.outdoor_map
          end
          return @outdoor_cache[map_id] = true if has_outdoor_neighbor
        end
      end
      return @outdoor_cache[map_id] = false
    rescue StandardError
      return false
    end

    def self.fill_borders?
      return false unless $game_map && $MapFactory
      id = $game_map.map_id
      return false unless outdoor_map?(id)
      md = GameData::MapMetadata.try_get(id)
      return false if md && md.dark_map
      return false if (darknessEffectOnMap(id) rescue false)
      return true
    end

    # A void cell continues the map's nearest edge: inside the map's span it
    # takes the edge row/column at its own position, outside it the edge pair
    # repeats in 2-tile steps (trees and cliffs are 2 tiles wide). Copying the
    # map's corner blocks along a whole side stamped corner buildings and
    # cliffs where the edge itself is trees or water.
    def self.edge_coord(v, limit)
      return 0 if limit <= 1
      return v if v >= 0 && v < limit
      return v % 2 if v < 0
      return limit - 2 + (v % 2)
    end

    def self.target_tone
      if Settings::TIME_SHADING && $game_map && outdoor_map?($game_map.map_id)
        return PBDayNight.getTone
      end
      return Tone.new(0, 0, 0, 0)
    end

    def self.blend(cur, tgt, step)
      diff = tgt - cur
      return tgt if diff.abs <= step
      return cur + (diff > 0 ? step : -step)
    end
  end
end

#-------------------------------------------------------------------------------
# Smooth pbDayNightTint (no 1-tile brightness snap across connected maps)
#-------------------------------------------------------------------------------
alias kif_mp_pbDayNightTint pbDayNightTint unless defined?(kif_mp_pbDayNightTint)
def pbDayNightTint(object)
  return if !$scene.is_a?(Scene_Map) || !$game_map
  tgt = KIF::MapPolish.target_tone
  last_map = object.instance_variable_get(:@kif_mp_map)
  cur_map = $game_map.map_id
  if last_map.nil?
    object.tone.set(tgt.red, tgt.green, tgt.blue, tgt.gray)
    object.instance_variable_set(:@kif_mp_map, cur_map)
    return
  end
  if last_map != cur_map
    object.instance_variable_set(:@kif_mp_map, cur_map)
  end
  t = object.tone
  dt = (Graphics.respond_to?(:delta_s) && Graphics.delta_s > 0 && Graphics.delta_s < 0.25) ? Graphics.delta_s : 0.025
  step = [255.0 * KIF::MapPolish::LERP_SPEED * dt, 4.0].max
  nr = KIF::MapPolish.blend(t.red, tgt.red, step)
  ng = KIF::MapPolish.blend(t.green, tgt.green, step)
  nb = KIF::MapPolish.blend(t.blue, tgt.blue, step)
  ngy = KIF::MapPolish.blend(t.gray, tgt.gray, step)
  t.set(nr, ng, nb, ngy)
end

#-------------------------------------------------------------------------------
# Smooth overworld weather transitions (DynamicWeather passes duration = 0,
# which snaps Sunny/Rain/Fog screen tones in 1 frame on walk-across borders).
#-------------------------------------------------------------------------------
if defined?(update_overworld_weather)
  alias kif_mp_update_overworld_weather update_overworld_weather unless defined?(kif_mp_update_overworld_weather)
  def update_overworld_weather(current_map)
    kif_mp_update_overworld_weather(current_map)
    if $scene.is_a?(Scene_Map) && $game_screen && $game_screen.weather_duration == 0
      $game_screen.weather_duration = 20
    end
  end
end

if defined?(RPG::Weather)
  class RPG::Weather
    alias kif_mp_fade_in fade_in unless method_defined?(:kif_mp_fade_in)
    def fade_in(new_type, weather_power, duration = 1)
      # On live map walk-across transitions, never snap weather/sun tone in 0 frames
      duration = 20 if duration.to_i == 0 && $scene.is_a?(Scene_Map) && @type != new_type
      kif_mp_fade_in(new_type, weather_power, duration)
    end
  end
end

#-------------------------------------------------------------------------------
# Always keep the camera centered on the player on outdoor non-dark maps
# (since the void-edge border fill below seamlessly extends the map border,
# unclamping prevents horizontal/vertical camera jumps when crossing between
# connected maps of different widths or connections). Indoor/small maps still
# clamp and center the room cleanly.
#-------------------------------------------------------------------------------
if defined?(KIF::MapZoom) && KIF::MapZoom.respond_to?(:clamp)
  class << KIF::MapZoom
    alias kif_mp_clamp clamp unless method_defined?(:kif_mp_clamp)

    # At Far the player stays centred and the border fill covers the rest; at
    # Normal (Widescreen) the camera keeps its edge stops: running past every
    # outdoor edge showed copied corner tiles in a hard band that followed the player
    def clamp(map, dx, dy)
      if map && zoomed? && KIF::MapPolish.outdoor_map?(map.map_id) && !dark?(map)
        return [dx.round, dy.round]
      end
      return kif_mp_clamp(map, dx, dy)
    end
  end
end

#-------------------------------------------------------------------------------
# Keep 2-hop connected maps synced with $game_map (e.g. Route 22 via Viridian
# City while walking on Route 1 in Widescreen / Far Zoom). PIF's setMapsInRange
# only updates 1-hop neighbors, which left 2-hop maps frozen in place chasing
# the edge of the screen instead of scrolling off and unloading.
#-------------------------------------------------------------------------------
if defined?(PokemonMapFactory)
  class PokemonMapFactory
    alias kif_mp_setMapsInRange setMapsInRange unless method_defined?(:kif_mp_setMapsInRange)

    def setMapsInRange
      kif_mp_setMapsInRange
      return if @fixup || !$game_map
      @fixup = true
      begin
        conns = MapFactoryHelper.getMapConnections
        seen = { $game_map.map_id => true }
        queue = [[$game_map.map_id, 0]]
        while (cur = queue.shift)
          mid, depth = cur
          next if depth >= 2
          mapA = getMapNoAdd(mid)
          next unless mapA && conns[mid]
          conns[mid].each do |conn|
            if conn[0] == mid
              other = conn[3]
              nx = (conn[4] - conn[1]) * Game_Map::REAL_RES_X + mapA.display_x
              ny = (conn[5] - conn[2]) * Game_Map::REAL_RES_Y + mapA.display_y
            else
              other = conn[0]
              nx = (conn[1] - conn[4]) * Game_Map::REAL_RES_X + mapA.display_x
              ny = (conn[2] - conn[5]) * Game_Map::REAL_RES_Y + mapA.display_y
            end
            next if seen[other]
            seen[other] = true
            if hasMap?(other) || MapFactoryHelper.mapInRangeById?(other, nx, ny)
              mapB = getMap(other)
              # Set ivars directly so snap_edges on a connected map (e.g. Route 22)
              # never pins its edge to x=0 and chases the player across another map.
              mapB.instance_variable_set(:@display_x, nx) if mapB.display_x != nx
              mapB.instance_variable_set(:@display_y, ny) if mapB.display_y != ny
              queue << [other, depth + 1]
            end
          end
        end
        kif_mp_sync_loaded_maps
      ensure
        @fixup = false
      end
    end

    # Fast pixel-accurate sync for already-loaded 2-hop maps during smooth walking
    def kif_mp_sync_loaded_maps
      return unless $game_map && @maps && @maps.length > 1
      conns = MapFactoryHelper.getMapConnections
      by_id = {}
      @maps.each { |m| by_id[m.map_id] = m if m }
      seen = { $game_map.map_id => true }
      queue = [[$game_map.map_id, 0]]
      while (cur = queue.shift)
        mid, depth = cur
        next if depth >= 3
        mapA = by_id[mid]
        next unless mapA && conns[mid]
        conns[mid].each do |conn|
          if conn[0] == mid
            other = conn[3]
            nx = (conn[4] - conn[1]) * Game_Map::REAL_RES_X + mapA.display_x
            ny = (conn[5] - conn[2]) * Game_Map::REAL_RES_Y + mapA.display_y
          else
            other = conn[0]
            nx = (conn[1] - conn[4]) * Game_Map::REAL_RES_X + mapA.display_x
            ny = (conn[2] - conn[5]) * Game_Map::REAL_RES_Y + mapA.display_y
          end
          next if seen[other]
          mapB = by_id[other]
          next unless mapB
          seen[other] = true
          mapB.instance_variable_set(:@display_x, nx) if mapB.display_x != nx
          mapB.instance_variable_set(:@display_y, ny) if mapB.display_y != ny
          queue << [other, depth + 1]
        end
      end
    end
  end
end

#-------------------------------------------------------------------------------
# Outdoor void-edge border fill in TilemapRenderer
#-------------------------------------------------------------------------------
class TilemapRenderer
  alias kif_mp_update update unless method_defined?(:kif_mp_update)

  def update
    $MapFactory.kif_mp_sync_loaded_maps if $MapFactory && $MapFactory.respond_to?(:kif_mp_sync_loaded_maps)
    kif_mp_update
    return unless KIF::MapPolish.fill_borders?
    map = $game_map
    return unless map && map.data && @tiles
    map_display_x = (map.display_x.to_f / Game_Map::X_SUBPIXELS).round
    map_display_x = ((map_display_x + (Graphics.width / 2)) * ZOOM_X) - (Graphics.width / 2) if ZOOM_X != 1
    map_display_y = (map.display_y.to_f / Game_Map::Y_SUBPIXELS).round
    map_display_y = ((map_display_y + (Graphics.height / 2)) * ZOOM_Y) - (Graphics.height / 2) if ZOOM_Y != 1
    ring = @kif_ring ? 1 : 0
    dx_tile = (map_display_x / DISPLAY_TILE_WIDTH) - ring
    dy_tile = (map_display_y / DISPLAY_TILE_HEIGHT) - ring
    w = map.width
    h = map.height
    @tiles.each_with_index do |col, i|
      tx = i + dx_tile
      col.each_with_index do |coord, j|
        # Only fill tiles left completely empty (void) after all loaded maps drew
        next if coord[0] && coord[0].bitmap && coord[0].visible
        ty = j + dy_tile
        bx = KIF::MapPolish.edge_coord(tx, w)
        by = KIF::MapPolish.edge_coord(ty, h)
        coord.each_with_index do |tile, layer|
          tile_id = map.data[bx, by, layer]
          refresh_tile(tile, i, j, map, layer, tile_id)
        end
      end
    end
  end
end
