#===============================================================================
# PERF-BOOT – compiled scripts (2026-12-01)
#   Every start parsed the ~950 script files (13.7 MB) again: ~0.6 s of the
#   ~1 s the scripts take to load. Their compiled form (Ruby's instruction
#   sequences) is kept in Cache/KIFBoot/scripts.kbc (~20 MB), per file, valid
#   for that file's size and time; the scripts load in ~0.5 s from it.
#   The scripts run as with PIF's loader (Data/Scripts.rxdata "Main"):
#     * top-level methods get the visibility PIF's eval gives them (tried
#       once at start; where that's public, "public;" goes in front of the
#       first line of code, so line numbers stay), the same file name in
#       errors and backtraces; every module's methods and constants were
#       compared after a start from text and from the cache: the same;
#     * a file that changed, a cache that's missing, unreadable, made by
#       another Ruby or failing its checksum: that file is compiled from its
#       text, as before;
#     * a start that ended while the scripts loaded (a crash) leaves a mark:
#       the next start compiles everything from text once;
#     * written once per start, when the last folder (999_Main) begins, and
#       only when something changed. No cache at all on an engine without
#       instruction sequences, in the test kit, or when it can't be written.
#   KIF's loader (990_KIF/000_CrashLog.rb) runs its scripts through here too.
#===============================================================================
$kif_boot_t0 ||= Process.clock_gettime(Process::CLOCK_MONOTONIC)   # the first script: start-up timing (LoadTiming.rb)

# (a playtest copy loads the root files twice: the first start stands)
unless defined?(KIFScriptCache)
module KIFScriptCache
  FILE    = "Cache/KIFBoot/scripts.kbc"
  MARK    = "Cache/KIFBoot/scripts.loading"
  FORMAT  = 1
  VERSION = "#{RUBY_DESCRIPTION} #{FORMAT}"

  @old = {}       # file => [size, mtime, crc, binary] read from the cache
  @new = {}       # what this start used, written at 999_Main
  @dirty = false
  @on = false
  @files = 0
  @hits = 0
  @public = false   # this Ruby makes a script's top-level methods public (eval inside the loader): "public;" goes in front

  def self.on?; return @on; end

  # [files run, of them from the cache, seconds from the first script to 999_Main]
  def self.stats; return [@files, @hits, @scripts_secs]; end

  # an engine with instruction sequences; not the test kit (it loads scripts its own way)
  def self.usable?
    return defined?(RubyVM::InstructionSequence) && RubyVM::InstructionSequence.respond_to?(:load_from_binary) &&
           defined?(Zlib) && !ENV["KIF_HEADLESS"] && !defined?(KIT_DIR) ? true : false
  end

  def self.start
    @on = usable?
    return unless @on
    @public = eval_makes_public?
    begin
      if File.exist?(MARK)
        @note = "the last start ended while its scripts loaded: compiled from text this time"
        @dirty = true
      elsif File.file?(FILE)
        data = Marshal.load(File.binread(FILE))
        @old = data[2] if data.is_a?(Array) && data[0] == FORMAT && data[1] == VERSION && data[2].is_a?(Hash)
      end
    rescue StandardError, ScriptError => e
      @old = {}   # an unreadable cache is made again
      @note = "cache unreadable, made again (#{e.class}: #{e.message})"
    end
    Dir.mkdir("Cache") unless File.directory?("Cache")
    Dir.mkdir("Cache/KIFBoot") unless File.directory?("Cache/KIFBoot")
    File.binwrite(MARK, "")
  rescue StandardError => e
    # a game folder that can't be written (or no probe): PIF's own eval, as before
    @on = false
    @old = {}
    @note = "not used (#{e.class}: #{e.message})"
  end

  # what PIF's loader does to a script's top-level method (eval inside a
  # top-level method; Ruby 3.1: public, 3.3: private), tried on one
  def self.eval_makes_public?
    TOPLEVEL_BINDING.eval("def kif_sc_probe(c); eval(c, nil, 'probe'); end")
    TOPLEVEL_BINDING.receiver.send(:kif_sc_probe, "def kif_sc_probe_m; end")
    return Object.public_method_defined?(:kif_sc_probe_m)
  ensure
    [:kif_sc_probe, :kif_sc_probe_m].each { |m| Object.send(:remove_method, m) rescue nil }
  end

  # "public;" in front of the first line of code: after comments (magic
  # comments stay first) and =begin blocks, on its own line, so lines stay
  def self.source(code)
    return code unless @public
    lines = code.lines
    block = false
    lines.each_with_index do |l, i|
      if block
        block = false if l.start_with?("=end")
      elsif l.start_with?("=begin")
        block = true
      elsif l =~ /\A\s*(#|\z)/
        next
      else
        return code if l.start_with?("__END__")
        lines[i] = "public;" + l
        return lines.join
      end
    end
    return code
  end

  # runs one script file (label: the name its errors carry, as PIF's eval(code, nil, label))
  def self.run(full, label)
    st = (File.stat(full) rescue nil)
    e = st && @old[full]
    iseq = nil
    if e && e[0] == st.size && e[1] == st.mtime.to_f && Zlib.crc32(e[3]) == e[2]
      iseq = (RubyVM::InstructionSequence.load_from_binary(e[3]) rescue nil)
      @new[full] = e if iseq
      @hits += 1 if iseq
    end
    @files += 1
    unless iseq
      code = File.open(full, "r") { |file| file.read }
      iseq = RubyVM::InstructionSequence.compile(source(code), label, label, 1)
      bin = (iseq.to_binary rescue nil)
      @new[full] = [st.size, st.mtime.to_f, Zlib.crc32(bin), bin] if bin && st
      @dirty = true
    end
    return iseq.eval
  end

  # 999_Main begins: every other script has loaded
  def self.finish
    @scripts_secs ||= Process.clock_gettime(Process::CLOCK_MONOTONIC) - $kif_boot_t0
    return unless @on
    @on = false
    if @dirty || @new.length != @old.length
      tmp = FILE + ".tmp"
      File.binwrite(tmp, Marshal.dump([FORMAT, VERSION, @new]))
      File.delete(FILE) if File.exist?(FILE)
      File.rename(tmp, FILE)
    end
    File.delete(MARK) if File.exist?(MARK)
  rescue StandardError => e
    @note = "cache not written (#{e.class}: #{e.message})"
  ensure
    @old = {}
    @new = {}
    KIF.log("Scripts: #{@note}") if @note && defined?(KIF.log)
  end
end


KIFScriptCache.start
end

# PIF's loader (Data/Scripts.rxdata "Main"), its scripts compiled through the cache
def load_scripts_from_folder(path)
  KIFScriptCache.finish if path.end_with?("/999_Main")
  files   = []
  folders = []
  ignored = ['.', '..', '.git', '.idea', '.gitignore']
  Dir.foreach(path) do |f|
    next if ignored.include?(f)
    (File.directory?(path + "/" + f)) ? folders.push(f) : files.push(f)
  end
  files.sort!
  files.each do |f|
    begin
      if KIFScriptCache.on?
        KIFScriptCache.run(path + "/" + f, f)
      else
        eval(File.open(path + "/" + f, "r") { |file| file.read }, nil, f)
      end
    rescue ScriptError
      raise ScriptError.new($!.message)
    rescue
      $!.message.sub!($!.message, traceback_report)
      raise_traceback_error
    end
  end
  folders.sort!
  folders.each do |folder|
    load_scripts_from_folder(path + "/" + folder)
  end
end
