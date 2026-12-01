#===============================================================================
# C-UI-02 – Widescreen (16:9)
#   Options > Graphics > Overworld > "Widescreen": Off (4:3, 512x384) / On
#   (16:9, 684x384). Global setting, On by default.
#
#   How it works:
#     - Resizes the mkxp-z canvas to 684x384 (16:9 at native 384 height,
#       with an exact 86 px horizontal margin around 512 px UIs).
#     - Overworld (Spriteset_Map, Spriteset_Global, TilemapRenderer, camera)
#       and the Living Title Screen render across the full 684x384 width.
#     - Fixed 512x384 UIs (battles, Summary, Party, Bag, Load, Settings,
#       Fusion Screen, message boxes) are automatically centered at x = 86 so
#       every sprite and button stays pixel-perfect with no stretching.
#===============================================================================
KIF::Options.define(:kif_widescreen, 1, :global)

KIF::Options.add(:graphics, :global) {
  EnumOption.new(_INTL("Widescreen"), [_INTL("Off"), _INTL("On")],
                 proc { $PokemonSystem.kif_widescreen },
                 proc { |value| $PokemonSystem.kif_widescreen = value; KIF::Widescreen.sync },
                 [_INTL("Classic 4:3 screen (512x384)."),
                  _INTL("16:9 widescreen (684x384) for the title screen and overworld, with menus centered.")])
}

module KIF
  module Widescreen
    BASE_W = 512
    BASE_H = 384
    WIDE_W = 684
    FOLDER = "C-UI-02_Widescreen"

    @full_depth = 0
    @applied_w  = nil

    def self.on?
      return false if ENV["KIF_HEADLESS"]
      return false unless $PokemonSystem && $PokemonSystem.respond_to?(:kif_widescreen)
      return false if defined?(KIF::Modules) && !KIF::Modules.active?(FOLDER)
      return $PokemonSystem.kif_widescreen.to_i == 1
    end

    def self.active?
      return Graphics.respond_to?(:width) && Graphics.width > BASE_W
    end

    # KIF draws the wide overworld: not while KIF's Far or a mod's own zoom draws it
    def self.camera?
      return active? && !(defined?(KIF::MapZoom) && (KIF::MapZoom.zoomed? || KIF::MapZoom.mod_zoom?))
    end

    def self.target_width
      return on? ? WIDE_W : BASE_W
    end

    def self.pad_x
      w = Graphics.respond_to?(:width) ? Graphics.width : BASE_W
      return w > BASE_W ? (w - BASE_W) / 2 : 0
    end

    def self.full_width?
      return @full_depth > 0
    end

    def self.full_width
      @full_depth += 1
      return yield
    ensure
      @full_depth = [@full_depth - 1, 0].max
    end

    def self.sync
      return unless Graphics.respond_to?(:resize_screen)
      want = target_width
      return if @applied_w == want && Graphics.width == want
      @applied_w = want
      Graphics.resize_screen(want, BASE_H)
      resize_overworld_viewports
      if defined?(Scene_Map) && $scene.is_a?(Scene_Map)
        $game_player.center($game_player.x, $game_player.y) if $game_player && $game_map
        r = ($scene.map_renderer rescue nil)
        r.refresh if r && !r.disposed?
      end
      KIF.log("Widescreen: #{want}x#{BASE_H}") if defined?(KIF.log)
    rescue StandardError => e
      KIF.log("Widescreen sync failed (#{e.class}: #{e.message})") if defined?(KIF.log)
    end

    def self.resize_overworld_viewports
      w = Graphics.width
      h = Graphics.height
      if defined?(Spriteset_Map)
        [:@@viewport0, :@@viewport1, :@@viewport3].each do |cv|
          next unless Spriteset_Map.class_variable_defined?(cv)
          vp = Spriteset_Map.class_variable_get(cv)
          vp.rect.set(0, 0, w, h) if vp && !vp.disposed?
        end
      end
      if defined?(Spriteset_Global) && Spriteset_Global.class_variable_defined?(:@@viewport2)
        vp = Spriteset_Global.class_variable_get(:@@viewport2)
        vp.rect.set(0, 0, w, h) if vp && !vp.disposed?
      end
    end

    def self.center_x_subpixels
      s = (defined?(KIF::MapZoom) && KIF::MapZoom.respond_to?(:scale)) ? KIF::MapZoom.scale : 1.0
      return ((Graphics.width / s / 2.0) - Game_Map::TILE_WIDTH / 2) * Game_Map::X_SUBPIXELS
    end
  end
end

KIF::Modules.watch(:graphics) { |_on| KIF::Widescreen.sync } if defined?(KIF::Modules)

#-------------------------------------------------------------------------------
# Resize screen on boot and whenever Screen Size changes
#-------------------------------------------------------------------------------
alias kif_ws_pbSetResizeFactor pbSetResizeFactor unless defined?(kif_ws_pbSetResizeFactor)
def pbSetResizeFactor(factor)
  if !$ResizeInitialized && Graphics.respond_to?(:resize_screen)
    w = KIF::Widescreen.target_width
    Graphics.resize_screen(w, KIF::Widescreen::BASE_H)
    $ResizeInitialized = true
    KIF::Widescreen.resize_overworld_viewports
  end
  ret = kif_ws_pbSetResizeFactor(factor)
  KIF::Widescreen.sync
  return ret
end

#-------------------------------------------------------------------------------
# Full-width overworld camera & TilemapRenderer grid
#   Uses prepend (matching MapZoom::PlayerCamera, never alias + prepend).
#   Centers both outdoor cameras (at 684/2) and small indoor rooms cleanly.
#-------------------------------------------------------------------------------
module KIF
  module Widescreen
    module PlayerCamera
      def ws_camera(rx, ry)
        cx = KIF::Widescreen.center_x_subpixels
        cy = (defined?(KIF::MapZoom) && KIF::MapZoom.zoomed?) ? KIF::MapZoom.center_y : Game_Player::SCREEN_CENTER_Y
        dx = rx - cx
        dy = ry - cy
        if defined?(KIF::MapZoom) && KIF::MapZoom.respond_to?(:clamp)
          dx, dy = KIF::MapZoom.clamp(self.map, dx, dy)
        end
        return [dx.round, dy.round]
      end

      def center(x, y)
        return super unless KIF::Widescreen.camera?
        dx, dy = ws_camera(x * Game_Map::REAL_RES_X, y * Game_Map::REAL_RES_Y)
        self.map.display_x = dx
        self.map.display_y = dy
      end

      def isCentered
        return super unless KIF::Widescreen.camera?
        dx, dy = ws_camera(x * Game_Map::REAL_RES_X, y * Game_Map::REAL_RES_Y)
        return self.map.display_x == dx && self.map.display_y == dy
      end

      def update_screen_position(last_real_x, last_real_y)
        return super unless KIF::Widescreen.camera?
        return if self.map.scrolling? || !(@moved_last_frame || @moved_this_frame)
        return if $game_temp.respond_to?(:map_locked) && $game_temp.map_locked
        dx, dy = ws_camera(@real_x, @real_y)
        self.map.display_x = dx
        self.map.display_y = dy
      end
    end
  end
end
Game_Player.prepend(KIF::Widescreen::PlayerCamera) unless Game_Player.ancestors.include?(KIF::Widescreen::PlayerCamera)

module MapFactoryHelper
  class << self
    alias kif_ws_mapInRange mapInRange? unless method_defined?(:kif_ws_mapInRange)
    alias kif_ws_mapInRangeById mapInRangeById? unless method_defined?(:kif_ws_mapInRangeById)

    def mapInRange?(map)
      return kif_ws_mapInRange(map) unless KIF::Widescreen.camera?
      return mz_in_range?(map.width, map.height, map.display_x, map.display_y) if respond_to?(:mz_in_range?)
      return kif_ws_mapInRange(map)
    end

    def mapInRangeById?(id, dispx, dispy)
      return kif_ws_mapInRangeById(id, dispx, dispy) unless KIF::Widescreen.camera?
      if respond_to?(:mz_in_range?)
        dims = getMapDims(id)
        return mz_in_range?(dims[0], dims[1], dispx, dispy)
      end
      return kif_ws_mapInRangeById(id, dispx, dispy)
    end
  end
end

class TilemapRenderer
  alias kif_ws_update update unless method_defined?(:kif_ws_update)
  def update
    kif_ws_fit_grid
    kif_ws_update
  end

  def kif_ws_fit_grid
    return unless KIF::Widescreen.camera?   # at Far, MapZoom sizes the grid; a mod's zoom keeps its own
    return if @ws_grid_w == Graphics.width
    @ws_grid_w = Graphics.width
    s = (defined?(KIF::MapZoom) && KIF::MapZoom.respond_to?(:scale)) ? KIF::MapZoom.scale : 1.0
    extra = @kif_ring ? 3 : 1
    cols = (Graphics.width.to_f / (DISPLAY_TILE_WIDTH * s)).ceil + extra
    rows = (Graphics.height.to_f / (DISPLAY_TILE_HEIGHT * s)).ceil + extra
    return if @tiles && @tiles.length == cols && @tiles_horizontal_count == cols && @tiles_vertical_count == rows
    @tiles.each { |col| col.each { |coord| coord.each { |tile| tile.dispose } } } if @tiles
    @tiles_horizontal_count = cols
    @tiles_vertical_count = rows
    @tiles = Array.new(cols) { Array.new(rows) { Array.new(3) { TileSprite.new(@viewport) } } }
    @old_tone = nil
    @old_color = nil
    @need_refresh = true
  end
end

#-------------------------------------------------------------------------------
# Full-width Living Title Screen, Pause Menu, and Location Signpost
#-------------------------------------------------------------------------------
if defined?(KifLivingTitle)
  class KifLivingTitle
    alias kif_ws_initialize initialize unless method_defined?(:kif_ws_initialize) || private_method_defined?(:kif_ws_initialize)
    def initialize(*args, &blk)
      KIF::Widescreen.full_width { kif_ws_initialize(*args, &blk) }
    end
  end
end

if defined?(PokemonPauseMenu_Scene)
  class PokemonPauseMenu_Scene
    alias kif_ws_pbStartScene pbStartScene unless method_defined?(:kif_ws_pbStartScene)
    def pbStartScene(*args, &blk)
      KIF::Widescreen.full_width { kif_ws_pbStartScene(*args, &blk) }
    end
  end
end

if defined?(LocationWindow)
  class LocationWindow
    alias kif_ws_initialize initialize unless method_defined?(:kif_ws_initialize) || private_method_defined?(:kif_ws_initialize)
    def initialize(*args, &blk)
      KIF::Widescreen.full_width { kif_ws_initialize(*args, &blk) }
    end
  end
end

if defined?(RPG::Weather)
  class RPG::Weather
    alias kif_ws_initialize initialize unless method_defined?(:kif_ws_initialize) || private_method_defined?(:kif_ws_initialize)
    def initialize(*args, &blk)
      KIF::Widescreen.full_width { kif_ws_initialize(*args, &blk) }
    end
  end
end

#-------------------------------------------------------------------------------
# Center KifSettingsScreen & message boxes cleanly in 16:9
#-------------------------------------------------------------------------------
if defined?(KifSettingsScreen)
  class KifSettingsScreen
    alias kif_ws_main main unless method_defined?(:kif_ws_main)
    def main
      KIF::Widescreen.full_width do
        self.class.push_active
        @viewport = Viewport.new(0, 0, Graphics.width, Graphics.height)
        @viewport.z = 99_999
        @bg_sprite = Sprite.new(@viewport)
        @bg_sprite.bitmap = Bitmap.new(KIF::Widescreen::WIDE_W, H)
        @bg_sprite.bitmap.fill_rect(0, 0, KIF::Widescreen::WIDE_W, H, Color.new(12, 16, 22))
        @sprite = Sprite.new(@viewport)
        @sprite.bitmap = Bitmap.new(W, H)
        @sprite.x = [(Graphics.width - W) / 2, 0].max
        refresh
        loop do
          Graphics.update
          Input.update
          break if handle_input == :close
          tick_description
          if @viewport && !@viewport.disposed? && @viewport.rect.width != Graphics.width
            @viewport.rect.set(0, 0, Graphics.width, Graphics.height)
            @sprite.x = [(Graphics.width - W) / 2, 0].max if @sprite && !@sprite.disposed?
          end
        end
        close_effects
      ensure
        self.class.pop_active
        @bg_sprite.bitmap.dispose if @bg_sprite && @bg_sprite.bitmap && !@bg_sprite.bitmap.disposed?
        @bg_sprite.dispose if @bg_sprite && !@bg_sprite.disposed?
        @sprite.bitmap.dispose if @sprite && @sprite.bitmap && !@sprite.bitmap.disposed?
        @sprite.dispose if @sprite && !@sprite.disposed?
        @viewport.dispose if @viewport && !@viewport.disposed?
      end
    end
  end
end

alias kif_ws_pbCreateMessageWindow pbCreateMessageWindow unless defined?(kif_ws_pbCreateMessageWindow)
def pbCreateMessageWindow(viewport = nil, skin = nil)
  w = kif_ws_pbCreateMessageWindow(viewport, skin)
  if !viewport && KIF::Widescreen.active? && w.respond_to?(:x=) && w.respond_to?(:width=)
    w.width = KIF::Widescreen::BASE_W
    w.x = KIF::Widescreen.pad_x
  end
  return w
end

#-------------------------------------------------------------------------------
# Automatically center fixed 512x384 UI / Battle viewports in 16:9
#-------------------------------------------------------------------------------
if defined?(Viewport)
  class Viewport
    class << self
      alias kif_ws_new new unless method_defined?(:kif_ws_new)
      def new(*args)
        vp = kif_ws_new(*args)
        if KIF::Widescreen.active? && !KIF::Widescreen.full_width? && args.length == 4
          x, y, w, h = args
          if x == 0 && y == 0 && h == KIF::Widescreen::BASE_H &&
             (w == KIF::Widescreen::BASE_W || w == Graphics.width)
            vp.rect.set(KIF::Widescreen.pad_x, 0, KIF::Widescreen::BASE_W, KIF::Widescreen::BASE_H)
          end
        end
        return vp
      end
    end
  end
end

#-------------------------------------------------------------------------------
# Party panels: PIF puts the right column at Graphics.width / 2, which is past
# the middle of the centered 512 px party screen (it was cut off).
#-------------------------------------------------------------------------------
[PokemonPartyPanel, PokemonPartyBlankPanel].each do |klass|
  klass.class_eval do
    alias_method :kif_ws_initialize, :initialize unless private_method_defined?(:kif_ws_initialize)
    def initialize(pokemon, index, viewport = nil)
      kif_ws_initialize(pokemon, index, viewport)
      self.x = (index % 2) * KIF::Widescreen::BASE_W / 2 if KIF::Widescreen.active?
    end
  end
end
