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
      begin
        self.class.push_active
        # only its own viewport is full width: screens its buttons open stay centered
        @viewport = Viewport.kif_ws_new(0, 0, Graphics.width, Graphics.height)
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

#-------------------------------------------------------------------------------
# Side fill: a centered 512 px screen's own background carries on out to the
# canvas edges instead of the map showing there. A tiled background (a plane)
# repeats; a fixed one has its left and right edge columns stretched out; below
# the art the sides are dark. The fill follows its background every frame
# (bitmap swaps, scrolling, fades, visibility) and goes away with it.
#   KIF::Widescreen.side_fill(sprite_or_plane)  - for screens that draw their
#   own background (returns nil when there is nothing to do)
#-------------------------------------------------------------------------------
module KIF
  module Widescreen
    DARK = Color.new(12, 16, 22)
    @fills = []

    def self.centered?(vp)
      return false unless vp && !vp.disposed? && active?
      return vp.rect.x == pad_x && vp.rect.width == BASE_W
    end

    # a screen that keeps its viewport alive after closing (battles) ends its fill here
    def self.release(vp)
      @fills.reject! { |f| f.vp_src.equal?(vp) && (f.dispose rescue nil; true) }
    end

    def self.side_fill(bg)
      return nil unless bg && !bg.disposed? && centered?(bg.viewport)
      @fills.reject! { |f| f.bg && f.bg.disposed? && (f.dispose rescue nil; true) }
      return nil if @fills.any? { |f| f.bg.equal?(bg) || f.vp_src.equal?(bg.viewport) }
      f = SideFill.new(bg, bg.viewport)
      @fills << f
      return f
    end

    # dark sides only, for as long as the viewport lives (a moving backdrop)
    def self.side_dark(vp)
      return nil unless centered?(vp)
      return nil if @fills.any? { |f| f.vp_src.equal?(vp) }
      f = SideFill.new(nil, vp)
      @fills << f
      return f
    end

    # the screen's background in a sprite hash: a plane, or a sprite at the
    # top left at least 512 px wide
    def self.fill_from_hash(sprites)
      return unless active? && sprites.is_a?(Hash)
      sprites.each_value do |s|
        next if s.nil? || (s.disposed? rescue true)
        next if s.is_a?(Window) || !s.respond_to?(:bitmap) || !s.respond_to?(:viewport)   # IconSprite is a SpriteWrapper, not a Sprite
        b = bitmap_of(s)
        next unless b && centered?(s.viewport)
        if s.is_a?(Plane) || (s.x <= 0 && s.y <= 0 && b.width >= BASE_W && b.height >= 256)
          side_fill(s)
          return
        end
      end
    end

    # an AnimatedPlane shows its picture only from its first update
    def self.bitmap_of(s)
      b = s.bitmap rescue nil
      if b.nil? && s.is_a?(AnimatedPlane)
        a = s.instance_variable_get(:@bitmap)
        b = a.bitmap if a.respond_to?(:bitmap)
      end
      return b && !b.disposed? ? b : nil
    end

    # the column to stretch over a side: the outermost of a few near the edge
    # with the fewest near-black pixels (art often has a frame cut at x = 0)
    EDGE_INSETS = [0, 4, 8, 16]
    # [column, near-black samples] for each side; a side with no clean column
    # (art with a box drawn right at its edge) uses the other side's if that is clearly cleaner
    def self.edge_cols(b)
      l = edge_col(b, :left, true)
      r = edge_col(b, :right, true)
      return [r[0], r[0]] if l[1] > r[1] + 2
      return [l[0], l[0]] if r[1] > l[1] + 2
      return [l[0], r[0]]
    end

    def self.edge_col(b, side, with_dark = false)
      best = nil
      best_dark = nil
      EDGE_INSETS.each do |d|
        x = side == :left ? d : b.width - 1 - d
        next if x < 0 || x >= b.width
        dark = 0
        (0...b.height).step(4) do |y|
          c = b.get_pixel(x, y)
          dark += 1 if c.alpha > 0 && c.red + c.green + c.blue < 120
        end
        if best_dark.nil? || dark < best_dark
          best = x
          best_dark = dark
        end
      end
      best ||= (side == :left ? 0 : b.width - 1)
      return with_dark ? [best, best_dark.to_i] : best
    end

    # backgrounds with boxes drawn at their edges: [cell x, y, w, h, header height]
    SIDE_TILES = {
      "Graphics/Pictures/Pokedex/bg_forms" => [422, 262, 64, 64, 50]   # Pokedex sprites page
    }
    def self.side_tile(bg)
      name = (bg.name rescue nil).to_s.sub(/\.png\z/i, "")
      return nil if name.empty?
      SIDE_TILES.each { |k, v| return v if name.end_with?(k) }
      return nil
    end

    def self.tick
      return if @fills.empty?
      @fills.reject! do |f|
        begin
          f.tick == :gone
        rescue StandardError
          (f.dispose rescue nil)
          true
        end
      end
    end

    class SideFill
      attr_reader :bg, :vp_src

      def initialize(bg, vp_src)
        @bg = bg
        @vp_src = vp_src
        @vp = @vp_src.kif_ws_reserve || Viewport.kif_ws_new(0, 0, Graphics.width, Graphics.height)
        @dark_bmp = Bitmap.new(1, 1)
        @dark_bmp.fill_rect(0, 0, 1, 1, DARK)
        @dark = Sprite.new(@vp)
        @dark.z = -1
        @dark.bitmap = @dark_bmp
        @dark.zoom_x = Graphics.width
        @dark.zoom_y = Graphics.height
        unless bg.nil?   # nil: dark only
          @strips = [Sprite.new(@vp), Sprite.new(@vp)]
          @strips.each { |s| s.z = 1 }
          # a small pattern repeats; full-screen art has its edge columns stretched
          if bg.is_a?(Plane)
            @plane = Plane.new(@vp)   # the engine's own plane: it tiles and scrolls (LargePlane ignores ox)
            @plane.z = 1
          end
        end
        @bmp = nil
        tick
      end

      def tick
        if (@bg && @bg.disposed?) || @vp_src.disposed? || !KIF::Widescreen.active?
          dispose
          return :gone
        end
        pad = KIF::Widescreen.pad_x
        # a reserve layer follows its screen's z in Viewport#z= (setting z here every
        # frame would lift it over the screen's other viewports at the same z)
        @vp.z = @vp_src.z - 1 unless @vp_src.kif_ws_reserve.equal?(@vp) || @vp.z == @vp_src.z - 1
        @vp.color = @vp_src.color
        @vp.tone = @vp_src.tone
        @vp.visible = @vp_src.visible && (@bg.nil? || @bg.visible)
        return :ok unless @bg
        b = KIF::Widescreen.bitmap_of(@bg)
        if b && b.width > 0
          tile = @plane && b.width < KIF::Widescreen::BASE_W
          @plane.visible = tile if @plane
          @strips.each { |s| s.visible = !tile }
          if tile
            @plane.bitmap = b unless b.equal?(@plane.bitmap)
            @plane.ox = (@bg.ox - pad) % b.width
            @plane.oy = @bg.oy
            @plane.color = @bg.color
            @plane.opacity = @bg.opacity
          else
            unless b.equal?(@bmp)
              @bmp = b
              lx, rx = KIF::Widescreen.edge_cols(b)
              spec = KIF::Widescreen.side_tile(@bg)
              strip_h = spec ? spec[4] : b.height
              @strips[0].bitmap = b
              @strips[0].src_rect.set(lx, 0, 1, strip_h)
              @strips[1].bitmap = b
              @strips[1].src_rect.set(rx, 0, 1, strip_h)
              set_tile(b, spec, pad)
            end
            @strips.each_with_index do |s, i|
              s.x = i == 0 ? 0 : pad + KIF::Widescreen::BASE_W
              s.y = @bg.respond_to?(:y) ? @bg.y : 0
              s.zoom_x = pad
              s.zoom_y = @bg.zoom_y
              s.color = @bg.color
              s.opacity = @bg.opacity
            end
            if @tile && !@tile.disposed?
              @tile.color = @bg.color
              @tile.opacity = @bg.opacity
            end
          end
        end
        @dark.color = @bg.color
        return :ok
      end

      # art whose edges are boxes and shadows (no clean column): the sides tile
      # one clean cell of its pattern below a stretched header
      def set_tile(b, spec, pad)
        if @tile
          @tile.bitmap.dispose if @tile.bitmap && !@tile.bitmap.disposed?
          @tile.dispose unless @tile.disposed?
          @tile = nil
        end
        return unless spec
        tx, ty, tw, th, = spec
        cell = Bitmap.new(tw, th)
        cell.blt(0, 0, b, Rect.new(tx, ty, tw, th))
        @tile = Plane.new(@vp)
        @tile.z = 0
        @tile.bitmap = cell
        @tile.ox = (-(pad + tx)) % tw
        @tile.oy = (-ty) % th
      end

      def dispose
        if @tile && !@tile.disposed?
          @tile.bitmap.dispose if @tile.bitmap && !@tile.bitmap.disposed?
          @tile.dispose
        end
        @plane.dispose if @plane && !@plane.disposed?
        (@strips || []).each { |s| s.dispose unless s.disposed? }
        @dark.dispose unless @dark.disposed?
        @dark_bmp.dispose unless @dark_bmp.disposed?
        @vp.visible = false unless @vp.disposed?   # a reserve layer goes with its screen's viewport
        @vp.dispose unless @vp.disposed? || @vp_src.kif_ws_reserve.equal?(@vp)
      end
    end
  end
end

module Graphics
  class << self
    alias kif_ws_update update unless method_defined?(:kif_ws_update)
    def update(*args)
      begin
        KIF::Widescreen.tick
      rescue StandardError => e
        # once, not 40 lines a second
        KIF.log("Widescreen: side fill failed (#{e.class}: #{e.message})") unless @kif_ws_tick_failed
        @kif_ws_tick_failed = true
      end
      kif_ws_update(*args)
    end
  end
end

# Battles: the classic backdrop's edges carry out to the sides; EBDX's moving
# backdrop gets dark sides
if defined?(PokeBattle_SceneEBDX)
  class PokeBattle_SceneEBDX
    alias kif_ws_initializeSprites initializeSprites unless method_defined?(:kif_ws_initializeSprites)
    def initializeSprites(*args, &blk)
      KIF::Widescreen.side_dark(@viewport) if @viewport && KIF::Widescreen.active?
      kif_ws_initializeSprites(*args, &blk)
    end

    # its own pbDisposeSprites does not call the classic one
    alias kif_ws_pbDisposeSprites pbDisposeSprites unless method_defined?(:kif_ws_pbDisposeSprites)
    def pbDisposeSprites(*args, &blk)
      KIF::Widescreen.release(@viewport) if @viewport
      kif_ws_pbDisposeSprites(*args, &blk)
    end
  end
end

# Battle intros cover the whole screen: the flash/fade layer (the first
# full-screen viewport pbBattleAnimation makes) and the VS animation; the battle
# that runs inside stays a centred 512 px screen
alias kif_ws_pbBattleAnimation pbBattleAnimation unless defined?(kif_ws_pbBattleAnimation)
def pbBattleAnimation(*args, &blk)
  KIF::Widescreen.fade_full { kif_ws_pbBattleAnimation(*args, &blk) }
end

alias kif_ws_pbBattleAnimationOverride pbBattleAnimationOverride unless defined?(kif_ws_pbBattleAnimationOverride)
def pbBattleAnimationOverride(*args, &blk)
  KIF::Widescreen.full_width { kif_ws_pbBattleAnimationOverride(*args, &blk) }
end

# EBDX evolution and hatching draw a moving scene: dark sides while it runs
[(defined?(PokemonEvolutionSceneEBDX) && PokemonEvolutionSceneEBDX),
 (defined?(PokemonEggHatchSceneEBDX) && PokemonEggHatchSceneEBDX)].compact.each do |klass|
  next unless klass.method_defined?(:update)
  klass.class_eval do
    alias_method :kif_ws_update, :update unless method_defined?(:kif_ws_update)
    def update(*args, &blk)
      if @viewport && !@kif_ws_dark && KIF::Widescreen.active?
        @kif_ws_dark = true
        KIF::Widescreen.side_dark(@viewport)
      end
      kif_ws_update(*args, &blk)
    end
  end
end

class PokeBattle_Scene
  # the battle keeps its viewport after it ends: the side fill must go with the sprites
  alias kif_ws_pbDisposeSprites pbDisposeSprites unless method_defined?(:kif_ws_pbDisposeSprites)
  def pbDisposeSprites(*args, &blk)
    KIF::Widescreen.release(@viewport) if @viewport
    kif_ws_pbDisposeSprites(*args, &blk)
  end

  alias kif_ws_pbInitSprites pbInitSprites unless method_defined?(:kif_ws_pbInitSprites)
  def pbInitSprites(*args, &blk)
    ret = kif_ws_pbInitSprites(*args, &blk)
    if KIF::Widescreen.active?
      ebdx = defined?(PokeBattle_SceneEBDX) && is_a?(PokeBattle_SceneEBDX)
      bg = @sprites && @sprites["battle_bg"]
      (ebdx || !bg) ? KIF::Widescreen.side_dark(@viewport) : KIF::Widescreen.side_fill(bg)
    end
    return ret
  end
end

# A tiled background: in a full-width viewport its art stays centred; in a
# centered one it repeats out to the edges
alias kif_ws_addBackgroundPlane addBackgroundPlane unless defined?(kif_ws_addBackgroundPlane)
def addBackgroundPlane(sprites, planename, background, viewport = nil)
  pl = kif_ws_addBackgroundPlane(sprites, planename, background, viewport)
  b = pl && KIF::Widescreen.bitmap_of(pl)
  if viewport && KIF::Widescreen.active? && b
    if viewport.rect.width > KIF::Widescreen::BASE_W
      bw = b.width
      pl.ox = (-KIF::Widescreen.pad_x) % bw if bw > 0
    else
      KIF::Widescreen.side_fill(pl)
    end
  end
  return pl
end

alias kif_ws_pbFadeInAndShow pbFadeInAndShow unless defined?(kif_ws_pbFadeInAndShow)
def pbFadeInAndShow(sprites, visiblesprites = nil, &blk)
  KIF::Widescreen.fill_from_hash(sprites)
  kif_ws_pbFadeInAndShow(sprites, visiblesprites, &blk)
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
# Window helpers measure a window's own viewport: a window inside a centered
# 512 px screen was placed against the 684 px canvas (172 px too far right)
#-------------------------------------------------------------------------------
module KIF
  module Widescreen
    def self.view_w(window)
      vp = window.viewport rescue nil
      return vp && !vp.disposed? ? vp.rect.width : Graphics.width
    end
  end
end

def pbBottomRight(window)
  window.x = KIF::Widescreen.view_w(window) - window.width
  window.y = Graphics.height - window.height
end

def pbBottomLeftLines(window, lines, width = nil)
  window.x = 0
  window.width = width ? width : KIF::Widescreen.view_w(window)
  window.height = (window.borderY rescue 32) + lines * 32
  window.y = Graphics.height - window.height
end

# Scene transitions (Essentials' Ruby transitions: FadeFromBlack after every
# plain Graphics.transition, e.g. the map appearing after a save loads,
# FadeToBlack, splash, stripes...) cover the whole canvas: each makes its own
# full-screen viewport, which the centring below would shrink to 512 px
if Graphics.singleton_class.method_defined?(:judge_special_transition) ||
   Graphics.singleton_class.private_method_defined?(:judge_special_transition)
  class << Graphics
    alias kif_ws_judge_special_transition judge_special_transition unless method_defined?(:kif_ws_judge_special_transition) || private_method_defined?(:kif_ws_judge_special_transition)
    def judge_special_transition(*args, &blk)
      KIF::Widescreen.full_width { kif_ws_judge_special_transition(*args, &blk) }
    end
  end
end

# Screen fades cover the whole canvas, not only the centered 512 px
alias kif_ws_pbFadeOutIn pbFadeOutIn unless defined?(kif_ws_pbFadeOutIn)
alias kif_ws_pbFadeOutInWithUpdate pbFadeOutInWithUpdate unless defined?(kif_ws_pbFadeOutInWithUpdate)
def pbFadeOutIn(*args, &blk)
  KIF::Widescreen.fade_full { kif_ws_pbFadeOutIn(*args, &blk) }
end
def pbFadeOutInWithUpdate(*args, &blk)
  KIF::Widescreen.fade_full { kif_ws_pbFadeOutInWithUpdate(*args, &blk) }
end

module KIF
  module Widescreen
    @fade_next = 0
    # the next full-screen viewport made (the fade's own, made first) stays full width
    def self.fade_full
      @fade_next += 1
      return yield
    ensure
      @fade_next = 0
    end

    def self.take_fade
      return false unless @fade_next > 0
      @fade_next -= 1
      return true
    end
  end
end

#-------------------------------------------------------------------------------
# Automatically center fixed 512x384 UI / Battle viewports in 16:9
#-------------------------------------------------------------------------------
if defined?(Viewport)
  class Viewport
    class << self
      alias kif_ws_new new unless method_defined?(:kif_ws_new)
      def new(*args)
        center = false
        if args.length == 4
          x, y, w, h = args
          if x == 0 && y == 0 && h == KIF::Widescreen::BASE_H &&
             (w == KIF::Widescreen::BASE_W || w == Graphics.width)
            fade = KIF::Widescreen.take_fade   # the fade's own viewport, Widescreen on or off
            center = KIF::Widescreen.active? && !(fade || KIF::Widescreen.full_width?)
          end
        end
        return kif_ws_new(*args) unless center
        # made first, so at the same z it draws under the screen: the side fill's layer
        reserve = kif_ws_new(0, 0, Graphics.width, Graphics.height)
        reserve.visible = false
        vp = kif_ws_new(*args)
        vp.rect.set(KIF::Widescreen.pad_x, 0, KIF::Widescreen::BASE_W, KIF::Widescreen::BASE_H)
        vp.instance_variable_set(:@kif_ws_reserve, reserve)
        return vp
      end
    end

    alias kif_ws_dispose dispose unless method_defined?(:kif_ws_dispose)
    def dispose
      r = @kif_ws_reserve
      @kif_ws_reserve = nil
      r.dispose if r && !r.disposed?
      kif_ws_dispose
    end

    def kif_ws_reserve; @kif_ws_reserve; end

    # setting z puts a viewport last among those at that z: the reserve goes
    # first so it stays just under its screen
    alias kif_ws_set_z z= unless method_defined?(:kif_ws_set_z)
    def z=(value)
      r = @kif_ws_reserve
      r.z = value if r && !r.disposed?
      kif_ws_set_z(value)
    end
  end
end

#-------------------------------------------------------------------------------
# Wide party screen: the party scene uses the full 684 px. Each panel is 342 px
# wide: the plain middle band of the panel art (x = 160) is stretched by 86 px
# and the HP bar, HP numbers and gender move right with it. Name, icon, level
# and status stay where they are. CANCEL and the help box move right too.
#-------------------------------------------------------------------------------
module KIF
  module Widescreen
    PANEL_CUT = 160   # a plain column in every Party/panel_* image

    # an AnimatedBitmap stand-in holding a stretched copy (for ChangelingSprite)
    class WideBitmap
      attr_reader :bitmap
      def initialize(src_anim, extra)
        @src = src_anim
        @bitmap = KIF::Widescreen.widen(src_anim.bitmap, extra, PANEL_CUT)
      end
      def update; end
      def dispose
        @bitmap.dispose if @bitmap && !@bitmap.disposed?
        @src.dispose if @src
      end
    end

    def self.widen(src, extra, cut)
      w = src.width
      h = src.height
      b = Bitmap.new(w + extra, h)
      b.blt(0, 0, src, Rect.new(0, 0, cut, h))
      b.blt(cut + extra, 0, src, Rect.new(cut, 0, w - cut, h))
      b.stretch_blt(Rect.new(cut, 0, extra, h), src, Rect.new(cut, 0, 1, h))
      return b
    end

    # how much wider than 256 a party panel in this viewport is (0 = classic)
    def self.party_extra(viewport)
      w = viewport && !viewport.disposed? ? viewport.rect.width : BASE_W
      return [w / 2 - BASE_W / 2, 0].max
    end

    # moves a rectangle of a bitmap right by dx (cleared behind)
    def self.shift_rect(bmp, x, y, w, h, dx)
      return if w <= 0 || h <= 0
      tmp = Bitmap.new(w, h)
      tmp.blt(0, 0, bmp, Rect.new(x, y, w, h))
      bmp.fill_rect(x, y, w, h, Color.new(0, 0, 0, 0))
      bmp.blt(x + dx, y, tmp, tmp.rect)
      tmp.dispose
    end
  end
end

class PokemonPartyPanel
  alias kif_ws_initialize initialize unless private_method_defined?(:kif_ws_initialize)
  def initialize(pokemon, index, viewport = nil)
    @kif_ws_extra = KIF::Widescreen.party_extra(viewport)
    kif_ws_initialize(pokemon, index, viewport)
    self.x = (index % 2) * (KIF::Widescreen::BASE_W / 2 + @kif_ws_extra)
    return if @kif_ws_extra == 0
    bms = @panelbgsprite.instance_variable_get(:@bitmaps)
    bms.keys.each { |k| bms[k] = KIF::Widescreen::WideBitmap.new(bms[k], @kif_ws_extra) }
    @refreshBitmap = true
    refresh
  end

  alias kif_ws_refresh refresh unless method_defined?(:kif_ws_refresh)
  def refresh
    return kif_ws_refresh if @refreshing
    redraw = @refreshBitmap
    kif_ws_refresh
    d = @kif_ws_extra.to_i
    return if d == 0 || disposed?
    @hpbgsprite.x = self.x + 96 + d if @hpbgsprite && !@hpbgsprite.disposed?
    return unless redraw && @overlaysprite && !@overlaysprite.disposed? && @overlaysprite.bitmap
    bmp = @overlaysprite.bitmap
    if @text && @text.length > 0
      KIF::Widescreen.shift_rect(bmp, 96, 44, 160, 54, d)    # annotation ("ABLE")
    else
      KIF::Widescreen.shift_rect(bmp, 126, 44, 130, 54, d)   # HP bar, HP numbers, lock icon
    end
    pbSetSystemFont(bmp)   # the name's own font (refresh ends on the small one)
    name_end = 96 + (bmp.text_size(@pokemon.name).width rescue 0)
    KIF::Widescreen.shift_rect(bmp, 218, 0, 38, 44, d) if name_end < 218   # gender
  end
end

class PokemonPartyBlankPanel
  alias kif_ws_initialize initialize unless private_method_defined?(:kif_ws_initialize)
  def initialize(pokemon, index, viewport = nil)
    kif_ws_initialize(pokemon, index, viewport)
    d = KIF::Widescreen.party_extra(viewport)
    self.x = (index % 2) * (KIF::Widescreen::BASE_W / 2 + d)
    return if d == 0
    @kif_ws_bmp = KIF::Widescreen.widen(@panelbgsprite.bitmap, d, KIF::Widescreen::PANEL_CUT)
    self.bitmap = @kif_ws_bmp
  end

  alias kif_ws_dispose dispose unless method_defined?(:kif_ws_dispose)
  def dispose
    kif_ws_dispose
    @kif_ws_bmp.dispose if @kif_ws_bmp && !@kif_ws_bmp.disposed?
  end
end

class PokemonPartyConfirmCancelSprite
  alias kif_ws_initialize initialize unless private_method_defined?(:kif_ws_initialize)
  def initialize(text, x, y, narrowbox = false, viewport = nil)
    kif_ws_initialize(text, x + 2 * KIF::Widescreen.party_extra(viewport), y, narrowbox, viewport)
  end
end

class PokemonParty_Scene
  alias kif_ws_pbStartScene pbStartScene unless method_defined?(:kif_ws_pbStartScene)
  def pbStartScene(*args, &blk)
    return kif_ws_pbStartScene(*args, &blk) unless KIF::Widescreen.active?
    KIF::Widescreen.full_width { kif_ws_pbStartScene(*args, &blk) }
  end

  alias kif_ws_pbSetHelpText pbSetHelpText unless method_defined?(:kif_ws_pbSetHelpText)
  def pbSetHelpText(helptext)
    kif_ws_pbSetHelpText(helptext)
    hw = @sprites["helpwindow"]
    hw.width += 2 * KIF::Widescreen.party_extra(@viewport) if hw
  end
end

# The player's picture on the trainer form, the clothes and hat screens and the
# hairdresser's is a window of its own, so it doesn't move with the centred screen
class TrainerClothesPreview
  alias kif_ws_initialize_preview initialize_preview unless method_defined?(:kif_ws_initialize_preview)
  def initialize_preview
    kif_ws_initialize_preview
    @playerSprite.x += KIF::Widescreen.pad_x
  end
end

# So is the form's age
class CharacterSelectionMenuView
  alias kif_ws_displayAge displayAge unless method_defined?(:kif_ws_displayAge)
  def displayAge(age, y_index)
    kif_ws_displayAge(age, y_index)
    Kernel.instance_variable_get(:@numT).each { |s| s.x += KIF::Widescreen.pad_x }
  end
end

# and the hairdresser's "Toggle Hat"
class ClothesShopView
  alias kif_ws_pbStartBuyOrSellScene pbStartBuyOrSellScene unless method_defined?(:kif_ws_pbStartBuyOrSellScene)
  def pbStartBuyOrSellScene(*args)
    old = (Kernel.instance_variable_get(:@hud) || []).dup
    kif_ws_pbStartBuyOrSellScene(*args)
    ((Kernel.instance_variable_get(:@hud) || []) - old).each { |s| s.x += KIF::Widescreen.pad_x }
  end
end
