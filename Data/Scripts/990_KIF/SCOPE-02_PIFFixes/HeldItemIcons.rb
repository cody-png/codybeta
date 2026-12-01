#===============================================================================
# SCOPE-02 - Held items show their own icon at half size in the party screen
# instead of the generic bag (HeldItemIconSprite#item=, 013_Items/
# 007_Item_Sprites.rb:142-153). A held icon of its own (an icon_item_<ID> file
# or one a mod registers) is still drawn as before.
# Always on. Date: 2026-12-01.
#===============================================================================
KIF.guard_base("013_Items/007_Item_Sprites.rb", 2468930432,
               "HeldItemIconSprite#item= (HeldItemIcons.rb)")

class HeldItemIconSprite
  GENERIC_HELD = ["Graphics/Pictures/Party/icon_item", "Graphics/Pictures/Party/icon_mail"]

  def item=(value)
    return if @item == value
    @item = value
    @animbitmap.dispose if @animbitmap
    @animbitmap = nil
    self.bitmap = nil
    return if !@item
    file = GameData::Item.held_icon_filename(@item)
    icon = GameData::Item.icon_filename(@item)
    small = GENERIC_HELD.include?(file) && icon && icon != "Graphics/Items/000" && pbResolveBitmap(icon)
    file = icon if small
    # half of a 48x48 icon, centered where the 16x16 bag sat
    self.zoom_x = self.zoom_y = (small ? 0.5 : 1.0)
    self.ox = self.oy = (small ? 8 : 0)
    @animbitmap = AnimatedBitmap.new(file)
    self.bitmap = @animbitmap.bitmap
  end
end
