#===============================================================================
#  009_EBDX_SceneAnimations.rb
#  Combined EBDX Scene Animations adapted for KIF Multiplayer
#
#  Contains:
#    - EliteBattle module: move/common animation storage and playback
#    - AnimationHelperEBDX: helper class for constructing battle animations
#    - EBBallBurst: ball burst particle animation class
#    - EBDustParticle: dust particle animation class
#
#  KIF Notes:
#    - DynamicPokemonSprite references removed; uses PokemonBattlerSprite instead
#    - DynamicTrainerSprite references removed; uses standard trainer sprites
#===============================================================================

#===============================================================================
#  Module core used to store and load common and move animations
#===============================================================================
module EliteBattle
  #-----------------------------------------------------------------------------
  # animation map
  @@physical = {}
  @@special = {}
  @@status = {}
  @@allOpp = {}
  @@nonUsr = {}
  @@multihit = {}
  #-----------------------------------------------------------------------------
  # registered animations
  @@moveAnimations = {}
  @@commonAnimations = {}
  #-----------------------------------------------------------------------------
  #  after a failed animation: drop its sprites and put the scene back
  #-----------------------------------------------------------------------------
  def self.restore_after_anim_error(scene, system)
    system[:helper].dispose rescue nil
    bg = scene.sprites["battlebg"]
    bg.focus if bg && bg.respond_to?(:focus) rescue nil
    scene.pbShowAllDataboxes if scene.introdone rescue nil
    scene.vector.reset rescue nil
  end
  #-----------------------------------------------------------------------------
  #  function used to run Move Animations with implicit variables
  #-----------------------------------------------------------------------------
  def self.withMoveParams(anim, id, scene, userindex, targetindex, hitnum, multihit, *args)
    # initialize wrapper and pass instance variables
    MultiplayerDebug.info("EBDX-ANIM", "withMoveParams START: id=#{id}, userindex=#{userindex}, targetindex=#{targetindex}") if defined?(MultiplayerDebug)
    scene.inMoveAnim = 0 if !anim.nil?
    wrapper = CallbackWrapper.new
    system  =   { :scene => scene, :battle => scene.battle, :sprites => scene.sprites,
                 :userSprite => scene.sprites["pokemon_#{userindex}"],
                 :targetSprite => scene.sprites["pokemon_#{targetindex}"],
                 :userDatabox => scene.sprites["dataBox_#{userindex}"],
                 :targetDatabox => scene.sprites["dataBox_#{targetindex}"],
                 :multiHit => multihit, :hitNum => hitnum, :itself => (userindex == targetindex),
                 :userIsPlayer => (userindex%2 == 0), :targetIsPlayer => (targetindex%2 == 0),
                 :vector => scene.vector, :battlers => scene.battlers, :opponent => scene.battle.opponent,
                 :userIndex => userindex, :targetIndex => targetindex, :viewport => scene.viewport
    }
    system[:helper] = AnimationHelperEBDX.new(system, id)
    wrapper.set(system)
    # run animation code
    success = false
    begin
      MultiplayerDebug.info("EBDX-ANIM", "withMoveParams EXECUTING animation...") if defined?(MultiplayerDebug)
      wrapper.execute(anim, *args)
      MultiplayerDebug.info("EBDX-ANIM", "withMoveParams SUCCESS") if defined?(MultiplayerDebug)
      success = true
    rescue => e
      # safety code, no need to crash game for bad animation
      msg  = "\r\nUnable to play animation for: #{id.to_s}\r\n"
      msg += "Error: #{e.message}\r\n"
      msg += "Backtrace:\r\n"
      e.backtrace[0, 10].each { |i| msg += "#{i}\r\n" }
      EliteBattle.log.warn(msg)
      MultiplayerDebug.warn("EBDX-ANIM", "withMoveParams FAILED: #{e.message}") if defined?(MultiplayerDebug)
      restore_after_anim_error(scene, system)
    ensure
      # Safety cleanup: reset viewport color/tone to prevent lingering tints
      # (e.g., if animation crashed after creating a dark overlay or setting viewport color)
      if scene && scene.viewport
        scene.viewport.color = Color.new(0, 0, 0, 0) rescue nil
        scene.viewport.tone = Tone.new(0, 0, 0, 0) rescue nil
      end
    end
    return success
  end
  #-----------------------------------------------------------------------------
  #  function used to run Common Animations with implicit variables
  #-----------------------------------------------------------------------------
  def self.withCommonParams(anim, id, scene, userindex, targetindex, hitnum, *args)
    # initialize wrapper and pass instance variables
    MultiplayerDebug.info("EBDX-ANIM", "withCommonParams START: id=#{id}, userindex=#{userindex}, targetindex=#{targetindex}") if defined?(MultiplayerDebug)
    wrapper = CallbackWrapper.new
    system  =   { :scene => scene, :battle => scene.battle, :sprites => scene.sprites,
                 :userSprite => scene.sprites["pokemon_#{userindex}"],
                 :targetSprite => scene.sprites["pokemon_#{targetindex}"],
                 :userDatabox => scene.sprites["dataBox_#{userindex}"],
                 :targetDatabox => scene.sprites["dataBox_#{targetindex}"],
                 :hitNum => hitnum, :itself => (userindex == targetindex),
                 :userIsPlayer => (userindex%2 == 0), :targetIsPlayer => (targetindex%2 == 0),
                 :vector => scene.vector, :battlers => scene.battlers, :opponent => scene.battle.opponent,
                 :userIndex => userindex, :targetIndex => targetindex, :viewport => scene.viewport
    }
    system[:helper] = AnimationHelperEBDX.new(system, id)
    wrapper.set(system)
    # run animation code
    success = false
    begin
      MultiplayerDebug.info("EBDX-ANIM", "withCommonParams EXECUTING animation...") if defined?(MultiplayerDebug)
      wrapper.execute(anim, *args)
      MultiplayerDebug.info("EBDX-ANIM", "withCommonParams SUCCESS") if defined?(MultiplayerDebug)
      success = true
    rescue => e
      # safety code, no need to crash game for bad animation
      msg  = "\r\nUnable to play animation for: #{id.to_s}\r\n"
      msg += "Error: #{e.message}\r\n"
      msg += "Backtrace:\r\n"
      e.backtrace[0, 10].each { |i| msg += "#{i}\r\n" }
      EliteBattle.log.warn(msg)
      MultiplayerDebug.warn("EBDX-ANIM", "withCommonParams FAILED: #{e.message}") if defined?(MultiplayerDebug)
      restore_after_anim_error(scene, system)
    ensure
      # Safety cleanup: reset viewport color/tone to prevent lingering tints
      if scene && scene.viewport
        scene.viewport.color = Color.new(0, 0, 0, 0) rescue nil
        scene.viewport.tone = Tone.new(0, 0, 0, 0) rescue nil
      end
    end
    return success
  end
  #-----------------------------------------------------------------------------
  #  function used to store Move Animations
  #-----------------------------------------------------------------------------
  #  019_EBDX_MoveAnimations.rb holds the 581 EBDX move animations as text
  #  (1.4 MB: ~0.35 s to compile on a PC at every start). It is evaluated the
  #  first time the registry is used (a battle animation, or a mod that
  #  defines or copies one), under the same file name and line numbers.
  #-----------------------------------------------------------------------------
  @@lazyMoveAnimations = nil
  @@afterMoveAnimations = []
  def self.lazy_move_animations(source)
    @@lazyMoveAnimations = source
  end
  # runs the block once the game's move animations are in (now, if they are):
  # for a change to one of them that must come after it
  def self.after_move_animations(&block)
    return block.call if @@lazyMoveAnimations.nil?
    @@afterMoveAnimations.push(block)
  end
  def self.load_move_animations
    source = @@lazyMoveAnimations
    return if source.nil?
    @@lazyMoveAnimations = nil
    eval(source, TOPLEVEL_BINDING, "019_EBDX_MoveAnimations.rb", 1)
    pending = @@afterMoveAnimations
    @@afterMoveAnimations = []
    pending.each { |b| b.call }
  end
  #-----------------------------------------------------------------------------
  def self.defineMoveAnimation(id, species = nil, process = nil, &block)
    load_move_animations
    if species.is_a?(Proc)
      process = species
      species = nil
    end
    # raise error message for incorrectly defined moves
    if process.nil? && block.nil?
      msg = "EBDX: No code block defined for move #{id}!"
      EliteBattle.log.error(msg)
    end
    # format ID for species specific move animation
    id = "#{species}=>#{id}" if !species.nil?
    # register regular move animation
    @@moveAnimations[id] = !process.nil? ? process : block
  end
  #-----------------------------------------------------------------------------
  #  function bulk copy Move Animations
  #-----------------------------------------------------------------------------
  def self.copyMoveAnimation(key, *args)
    load_move_animations
    return if !@@moveAnimations.has_key?(key)
    for k in args
      next if key == k
      @@moveAnimations[k] = key
    end
  end
  #-----------------------------------------------------------------------------
  #  function used to load Move Animations
  #-----------------------------------------------------------------------------
  def self.playMoveAnimation(id, scene, userindex, targetindex, hitnum = 0, multihit = false, species = nil, *args)
    load_move_animations
    # Normalize string IDs to symbols - animations are always registered with symbol keys
    id = id.to_sym if id.is_a?(String)
    MultiplayerDebug.info("EBDX-ANIM", "playMoveAnimation: id=#{id.inspect}, registered=#{@@moveAnimations.has_key?(id)}, all_keys=#{@@moveAnimations.keys.inspect}") if defined?(MultiplayerDebug)
    # attempt to play species specific move animation
    if !species.nil? && @@moveAnimations.has_key?("#{species}=>#{id}")
      return self.withMoveParams(@@moveAnimations["#{species}=>#{id}"], id, scene, userindex, targetindex, hitnum, multihit, *args)
    end
    # attempt to play regular move animation
    if !@@moveAnimations.has_key?(id)
      EliteBattle.log.debug("No EBDX Move Animation found for: #{id}")
      return false
    end
    # playback of cloned move animations
    if @@moveAnimations[id].is_a?(Symbol)
      return self.withMoveParams(@@moveAnimations[@@moveAnimations[id]], id, scene, userindex, targetindex, hitnum, multihit, *args)
    # playback of regular move animations
    else
      return self.withMoveParams(@@moveAnimations[id], id, scene, userindex, targetindex, hitnum, multihit, *args)
    end
  end
  #-----------------------------------------------------------------------------
  #  function used to get all defined animations (for Debug purposes)
  #-----------------------------------------------------------------------------
  def self.getDefinedAnimations
    load_move_animations
    moves = []; common = []
    for key in @@moveAnimations.keys
      key = getConstantName(PBMoves, key) if key.is_a?(Numeric)
      moves.push(key.to_s)
    end
    for key in @@commonAnimations.keys
      common.push(key.to_s)
    end
    return moves, common
  end
  #-----------------------------------------------------------------------------
  #  function used to store Common Animations
  #-----------------------------------------------------------------------------
  def self.defineCommonAnimation(symbol, process = nil, &block)
    @@commonAnimations[symbol] = !process.nil? ? process : block
  end
  #-----------------------------------------------------------------------------
  #  function bulk copy Common Animations
  #-----------------------------------------------------------------------------
  def self.copyCommonAnimation(key, *args)
    return if !@@commonAnimations.has_key?(key)
    for k in args
      next if key == k
      @@commonAnimations[k] = key
    end
  end
  #-----------------------------------------------------------------------------
  #  function used to load Common Animations
  #-----------------------------------------------------------------------------
  def self.playCommonAnimation(id, scene, userindex, targetindex = nil, hitnum = 0, *args)
    targetindex = userindex if targetindex.nil?
    MultiplayerDebug.info("EBDX-ANIM", "playCommonAnimation: id=#{id.inspect}, registered=#{@@commonAnimations.has_key?(id)}, all_keys=#{@@commonAnimations.keys.inspect}") if defined?(MultiplayerDebug)
    if !@@commonAnimations.has_key?(id)
      EliteBattle.log.debug("No EBDX Common Animation found for: #{id}")
      return false
    end
    # playback of cloned common animations
    if @@commonAnimations[id].is_a?(Symbol)
      return self.withCommonParams(@@commonAnimations[@@commonAnimations[id]], id, scene, userindex, targetindex, hitnum, *args)
    # playback of regular common animations
    else
      return self.withCommonParams(@@commonAnimations[id], id, scene, userindex, targetindex, hitnum, *args)
    end
  end
  #-----------------------------------------------------------------------------
  #  map move to one of global animations
  #-----------------------------------------------------------------------------
  def self.mapMoveGlobal(scene, type, userindex, targetindex, hitnum, multihit, multitarget, category)
    return false if type.nil?
    id = nil
    id = @@allOpp[type] if id.nil? && multitarget == :AllFoes
    id = @@nonUsr[type] if id.nil? && multitarget == :AllNearFoes
    id = @@multihit[type] if id.nil? && multihit
    id = [@@physical, @@special, @@status][category][type] if id.nil?
    return false if id.nil?
    return false if hitnum > 0
    return EliteBattle.playMoveAnimation(id, scene, userindex, targetindex, 0, multihit)
  end
  #-----------------------------------------------------------------------------
end

#===============================================================================
#  Animation helper for constructing battle animations
#===============================================================================
class AnimationHelperEBDX
  attr_accessor :anchor, :buffer
  attr_reader :cur_frame, :max_duration, :components
  #-----------------------------------------------------------------------------
  #  main constructor for helper
  #-----------------------------------------------------------------------------
  def initialize(data, anim)
    # configure component variables
    @data = data
    @anim = anim
    @scene = data[:scene]
    @sprites = data[:sprites]
    @vector = data[:vector]
    @components = {}
    @anchor = false
    # default functions for animation components
    @comp_func = {
      "finished?" => "return @finished",
      "hit=(val)" => "@with_hit=val",
      "hit?" => "return @hit",
      "default_duration" => "return @options[:duration] ? @options[:duration] : 1.5",
      "dispose" => "@sprites.keys.each{|k|@sprites[k].dispose};self.reset"
    }
    # configure components to calculate
    @max_duration = 0.0
    @cur_frame = 0.0
    @fin_frame = -1
    @buffer = 0.5
    @all_finished = false
  end
  #-----------------------------------------------------------------------------
  #  register animation helper component
  #-----------------------------------------------------------------------------
  def add_component(id, type, start, duration, options = {})
    if !id.is_a?(Symbol) && !id.is_a?(String)
      EliteBattle.log.warn("Animation component ID for animation `#{@anim.to_s}` has to be expressed as a string or symbol. #{id} is not valid.")
    elsif eval("defined?(EBDX_Anim_#{type.to_s.upcase})")
      # exception for basic sprites (to apply stacked effects)
      if type == :BASIC_SPRITE && @components.keys.include?(id)
        i = 0
        loop do
          break if !@components.keys.include?("#{id}_#{i}"); i += 1
        end
        # set new ID and modify options
        options[:sprite] = @components[id].sprite
        id = "#{id}_#{i}"
      end
      # construct component
      @components[id] = eval("EBDX_Anim_#{type.to_s.upcase}.new")
      # set the mandatory config variables for each component
      { :options => options,
        :start => start,
        :duration => duration,
        :hit => false,
        :with_hit => nil,
        :hit_time => 0,
        :finished => false,
        :sprites => {}
      }.each { |key, value| @components[id].instance_variable_set("@#{key.to_s}", value) }
      # define mandatory setter and getter
      [:start, :duration, :finished, :hit_time, :with_hit
      ].each { |arg| @components[id].singleton_class.class_eval("def #{arg.to_s};@#{arg.to_s};end") }
      [:start, :duration, :finished].each { |arg| @components[id].singleton_class.class_eval("def #{arg.to_s}=(val);@#{arg.to_s}=val;end") }
      # define other mandatory functions
      @comp_func.each do |key, func|
        func = "def #{key};#{func};end"
        key = key.include?("=") ? key.split("=")[0] : key
        @components[id].singleton_class.class_eval(func) if !@components[id].singleton_class.method_defined?(key.to_sym)
      end
      # associate all the instance variables
      @data.each do |key, value|
        next if [:sprites].include?(key)
        @components[id].instance_variable_set("@#{key.to_s}", value)
      end
      # begin configuration
      @components[id].configure
      # calculate overall animation duration
      self.calc_duration(id)
    else
      # print message if component not found
      EliteBattle.log.warn("Cannot load non-existent animation component for animation `#{@anim.to_s}`: EBDX_Anim_#{type.to_s.upcase}.")
    end
  end
  #-----------------------------------------------------------------------------
  #  play constructed animation
  #-----------------------------------------------------------------------------
  def play
    @sprites["battlebg"].defocus
    # start the main loop
    loop do
      break if @cur_frame > (@all_finished ? @fin_frame : @max_duration)
      @anchor = false
      @all_finished = true
      # play components
      for key in @components.keys
        comp = @components[key]
        if @cur_frame >= (comp.start)
          next if comp.with_hit && !@components[comp.with_hit].hit?
          comp.finished = true if self.elapsed(comp, true) > comp.duration - @buffer
          comp.play
        end
        @all_finished = false if !comp.finished?
      end
      # update scene
      @scene.wait(1, @anchor)
      # increment by delta
      @cur_frame += 1.0/(self.delta*40.0)
      # register animation for end of life if all components have finished
      @fin_frame = @cur_frame + (@buffer*Graphics.frame_rate)/(self.delta*40.0) if @all_finished && @fin_frame < 0
    end
    # dispose of the components
    self.dispose
    @sprites["battlebg"].focus
    @vector.reset if !@data[:multiHit]
    @vector.inc = 0.2
  end
  #-----------------------------------------------------------------------------
  #  calculate duration for component
  #-----------------------------------------------------------------------------
  def calc_duration(id)
    comp = @components[id]
    # basic duration calculation
    if comp.start.is_a?(Numeric) && comp.duration.is_a?(Numeric)
      @max_duration = [@max_duration, (comp.start + comp.duration)].max
      return
    end
    # duration based on components
    if @components.has_key?(comp.start)
      # register start time
      start = @components[comp.start].start
      # calculate based on association
      if comp.duration.is_a?(Numeric)
        duration = comp.duration
      elsif [:WITH, :HIT].include?(comp.duration)
        comp.hit = comp.start if comp.duration == :HIT
        duration = @components[comp.start].duration
      elsif comp.duration == :MID
        start = @components[comp.start].start + @components[comp.start].duration/2.0
        duration = comp.default_duration
      elsif comp.duration == :AFTER
        start = @components[comp.start].start + @components[comp.start].duration
        duration = comp.default_duration
      end
      # apply new start and duration
      comp.start = start
      comp.duration = duration
      # calculate max duration
      @max_duration = [@max_duration, (start + duration)].max
    else
      # failsafe
      comp.start = 0
      comp.duration = 0
    end
  end
  #-----------------------------------------------------------------------------
  #  utility functions
  #-----------------------------------------------------------------------------
  def dispose; @components.keys.each { |k| @components[k].dispose }; end
  def delta; return Graphics.frame_rate/40.0; end
  def elapsed(comp, local = false)
    # get the number of frames elapsed from the component animation start
    return @cur_frame - comp.start if !comp.with_hit || local
    return @cur_frame - (@components[comp.with_hit].start + @components[comp.with_hit].hit_time)
  end
  #-----------------------------------------------------------------------------
end

#===============================================================================
#  Class handling the ball burst animation
#===============================================================================
class EBBallBurst
  #-----------------------------------------------------------------------------
  #  class inspector
  #-----------------------------------------------------------------------------
  def inspect
    str = self.to_s.chop
    str << format(' ball type: %s>', @balltype)
    return str
  end
  #-----------------------------------------------------------------------------
  #  class constructor; setting up all the particles
  #-----------------------------------------------------------------------------
  def initialize(viewport, x = 0, y = 0, z = 50, factor = 1, balltype = :POKEBALL)
    # defaults to regular Pokeball particles if specific ones cannot be found
    balltype = :POKEBALL if pbResolveBitmap("Graphics/EBDX/Animations/Ballburst/#{balltype.to_s}_shine").nil?
    # configuring main variables
    @balltype = balltype
    @viewport = viewport
    @factor = factor
    @fp = {}; @index = 0; @tone = 255.0
    @pzoom = []; @szoom = []; @poy = []; @rangl = []; @rad = []
    @catching = false
    @recall = false
    # ray particles
    for j in 0...8
      @fp["s#{j}"] = Sprite.new(@viewport)
      @fp["s#{j}"].bitmap = pbBitmap("Graphics/EBDX/Animations/Ballburst/#{balltype.to_s}_ray")
      @fp["s#{j}"].oy = @fp["s#{j}"].bitmap.height/2
      @fp["s#{j}"].zoom_x = 0
      @fp["s#{j}"].zoom_y = 0
      @fp["s#{j}"].tone = Tone.new(255,255,255)
      @fp["s#{j}"].x = x
      @fp["s#{j}"].y = y
      @fp["s#{j}"].z = z
      @fp["s#{j}"].angle = rand(360)
      @szoom.push([1.0,1.25,0.75,0.5][rand(4)]*@factor)
    end
    # inner glow particle
    @fp["cir"] = Sprite.new(@viewport)
    @fp["cir"].bitmap = pbBitmap("Graphics/EBDX/Animations/Ballburst/#{balltype.to_s}_shine")
    @fp["cir"].center!
    @fp["cir"].x = x
    @fp["cir"].y = y
    @fp["cir"].zoom_x = 0
    @fp["cir"].zoom_y = 0
    @fp["cir"].tone = Tone.new(255,255,255)
    @fp["cir"].z = z
    # additional particle effects
    for k in 0...16
      str = ["particle","eff"][rand(2)]
      @fp["p#{k}"] = Sprite.new(@viewport)
      @fp["p#{k}"].bitmap = pbBitmap("Graphics/EBDX/Animations/Ballburst/#{balltype.to_s}_#{str}")
      @fp["p#{k}"].center!
      @pzoom.push([1.0,0.3,0.75,0.5][rand(4)]*@factor)
      @fp["p#{k}"].zoom_x = 1*@factor
      @fp["p#{k}"].zoom_y = 1*@factor
      @fp["p#{k}"].tone = Tone.new(255,255,255)
      @fp["p#{k}"].x = x
      @fp["p#{k}"].y = y
      @fp["p#{k}"].z = z
      @fp["p#{k}"].opacity = 0
      @fp["p#{k}"].angle = rand(360)
      @rangl.push(rand(360))
      @poy.push(rand(4)+3)
      @rad.push(0)
    end
    # applies coordinates throughout whole class
    @x = x; @y = y; @z = z
  end
  #-----------------------------------------------------------------------------
  #  updates the entire animation
  #-----------------------------------------------------------------------------
  def update
    # reverses the animation if capturing a Pokemon
    return self.reverse if @catching
    # @index mainly used for animation frame separation
    # animates ray particles
    for j in 0...8
      next if @index < 4; next if j > (@index-4)/2
      @fp["s#{j}"].zoom_x += (@szoom[j]*0.1)
      @fp["s#{j}"].zoom_y += (@szoom[j]*0.1)
      @fp["s#{j}"].opacity -= 8 if @fp["s#{j}"].zoom_x >= 1
    end
    # animates additional particle effects
    for k in 0...16
      next if @index < 4; next if k > (@index-4)
      @fp["p#{k}"].opacity += 25.5 if @index < 22
      @fp["p#{k}"].zoom_x -= (@fp["p#{k}"].zoom_x - @pzoom[k])*0.1
      @fp["p#{k}"].zoom_y -= (@fp["p#{k}"].zoom_y - @pzoom[k])*0.1
      a = @rangl[k]
      @rad[k] += @poy[k]*@factor; r = @rad[k]
      x = @x + r*Math.cos(a*(Math::PI/180))
      y = @y - r*Math.sin(a*(Math::PI/180))
      @fp["p#{k}"].x = x
      @fp["p#{k}"].y = y
      @fp["p#{k}"].angle += 4
    end
    # changes the opacity value depending on position in animation
    if @index >= 22
      for j in 0...8
        @fp["s#{j}"].opacity -= 26
      end
      for k in 0...16
        @fp["p#{k}"].opacity -= 26
      end
      @fp["cir"].opacity -= 26
    end
    # changes tone of animation depending on position in animation
    @tone -= 25.5 if @index >= 4 && @tone > 0
    for j in 0...8
      @fp["s#{j}"].tone = Tone.new(@tone,@tone,@tone)
    end
    for k in 0...16
      @fp["p#{k}"].tone = Tone.new(@tone,@tone,@tone)
    end
    # animates center shine
    @fp["cir"].tone = Tone.new(@tone,@tone,@tone)
    @fp["cir"].zoom_x += (@factor*1.5 - @fp["cir"].zoom_x)*0.06
    @fp["cir"].zoom_y += (@factor*1.5 - @fp["cir"].zoom_y)*0.06
    @fp["cir"].angle -= 4 if $PokemonSystem.screensize < 2
    # increments index
    @index += 1
  end
  #-----------------------------------------------------------------------------
  #  plays reversed animation
  #-----------------------------------------------------------------------------
  def reverse
    # changes tone of animation depending on position in animation
    @tone -= 25.5 if @index >= 4 && @tone > 0
    # animates shine (but not if recalling battlers)
    for j in 0...8
      next if @index < 4; next if j > (@index-4)/2; next if @recall
      @fp["s#{j}"].zoom_x += (@szoom[j]*0.1)
      @fp["s#{j}"].zoom_y += (@szoom[j]*0.1)
      @fp["s#{j}"].opacity -= 8 if @fp["s#{j}"].zoom_x >= 1
    end
    if @index >= 22
      for j in 0...8
        @fp["s#{j}"].opacity -= 26
      end
    end
    for j in 0...8
      @fp["s#{j}"].tone = Tone.new(@tone,@tone,@tone)
    end
    # animates additional particles
    for k in 0...16
      a = k*22.5 + 11.5 + @index*4
      r = 128*@factor - @index*8*@factor
      x = @x + r*Math.cos(a*(Math::PI/180))
      y = @y - r*Math.sin(a*(Math::PI/180))
      @fp["p#{k}"].x = x
      @fp["p#{k}"].y = y
      @fp["p#{k}"].angle += 8
      @fp["p#{k}"].opacity += 32 if @index < 8
      @fp["p#{k}"].opacity -= 32 if @index >= 8
    end
    # animates central shine particle
    @fp["cir"].tone = Tone.new(@tone,@tone,@tone)
    @fp["cir"].zoom_x -= (@fp["cir"].zoom_x - 0.5*@factor)*0.06
    @fp["cir"].zoom_y -= (@fp["cir"].zoom_y - 0.5*@factor)*0.06
    @fp["cir"].opacity += 25.5 if @index < 16
    @fp["cir"].opacity -= 16 if @index >= 16
    @fp["cir"].angle -= 4 if $PokemonSystem.screensize < 2
    # increments index
    @index += 1
  end
  #-----------------------------------------------------------------------------
  #  disposes all particle effects
  #-----------------------------------------------------------------------------
  def dispose
    pbDisposeSpriteHash(@fp)
  end
  #-----------------------------------------------------------------------------
  #  configures animation for when capturing Pokemon
  #-----------------------------------------------------------------------------
  def catching
    @catching = true
    for k in 0...16
      a = k*22.5 + 11.5
      r = 128*@factor
      x = @x + r*Math.cos(a*(Math::PI/180))
      y = @y - r*Math.sin(a*(Math::PI/180))
      @fp["p#{k}"].x = x
      @fp["p#{k}"].y = y
      @fp["p#{k}"].tone = Tone.new(0,0,0)
      @fp["p#{k}"].opacity = 0
      str = ["particle", "eff"][k%2]
      @fp["p#{k}"].bitmap = pbBitmap("Graphics/EBDX/Animations/Ballburst/#{@balltype.to_s}_#{str}")
      @fp["p#{k}"].ox = @fp["p#{k}"].bitmap.width/2
      @fp["p#{k}"].oy = @fp["p#{k}"].bitmap.height/2
    end
    @fp["cir"].zoom_x = 2*@factor
    @fp["cir"].zoom_y = 2*@factor
  end
  #-----------------------------------------------------------------------------
  #  configures animation for when Recalling
  #-----------------------------------------------------------------------------
  def recall
    @recall = true
    self.catching
  end
  #-----------------------------------------------------------------------------
end

#===============================================================================
#  Class handling the dust animation when heavy battlers enter scene
#===============================================================================
class EBDustParticle
  #-----------------------------------------------------------------------------
  #  class inspector
  #-----------------------------------------------------------------------------
  def inspect
    str = self.to_s.chop
    str << format(' sprite: %s>', @sprite.inspect)
    return str
  end
  #-----------------------------------------------------------------------------
  #  class constructor
  #-----------------------------------------------------------------------------
  def initialize(viewport, sprite, factor = 1)
    @viewport = viewport
    @sprite = sprite
    @x = sprite.x; @y = sprite.y; @z = sprite.z
    @factor = sprite.zoom_x
    @index = 0; @fp = {}
    width = sprite.bitmap.width/2 - 16
    @max = 16 + (width/16)
    # initializes all the particles
    for j in 0...@max
      @fp["#{j}"] = Sprite.new(@viewport)
      @fp["#{j}"].bitmap = pbBitmap("Graphics/EBDX/Animations/Moves/ebDustParticle")
      @fp["#{j}"].ox = @fp["#{j}"].bitmap.width/2
      @fp["#{j}"].oy = @fp["#{j}"].bitmap.height/2
      @fp["#{j}"].opacity = 0
      @fp["#{j}"].angle = rand(360)
      @fp["#{j}"].x = @x - width*@factor + rand(width*2*@factor)
      @fp["#{j}"].y = @y - 16*@factor + rand(32*@factor)
      @fp["#{j}"].z = @z + (@fp["#{j}"].y < @y ? -1 : 1)
      zoom = [1,0.8,0.9,0.7][rand(4)]
      @fp["#{j}"].zoom_x = zoom*@factor
      @fp["#{j}"].zoom_y = zoom*@factor
    end
  end
  #-----------------------------------------------------------------------------
  #  updates animation frame
  #-----------------------------------------------------------------------------
  def update
    i = @index
    for j in 0...@max
      @fp["#{j}"].opacity += 25.5 if i < 10
      @fp["#{j}"].opacity -= 25.5 if i >= 14
      if @fp["#{j}"].x >= @x
        @fp["#{j}"].angle += 4
        @fp["#{j}"].x += 2
      else
        @fp["#{j}"].angle -= 4
        @fp["#{j}"].x -= 2
      end
    end
    @index += 1
  end
  #-----------------------------------------------------------------------------
  #  disposes of particles
  #-----------------------------------------------------------------------------
  def dispose
    pbDisposeSpriteHash(@fp)
  end
  #-----------------------------------------------------------------------------
end
