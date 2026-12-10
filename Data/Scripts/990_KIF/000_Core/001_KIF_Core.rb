#===============================================================================
# KIF core helpers
#===============================================================================
module KIF
  # Folder that holds Game.rxdata. KIF keeps its marker files (*.krs) and
  # option presets (*.kro) here.
  def self.save_dir
    return File.dirname(SaveData::FILE_PATH)
  rescue
    return "."
  end

  # KIF "backdoor" marker files: DemICE.krs, Kurayami.krs, NoIntro.krs.
  # KIF checks the save folder (and, for DemICE.krs, the game folder).
  def self.marker?(filename)
    return File.exist?(File.join(save_dir, filename)) || File.exist?(filename)
  rescue
    return false
  end

  # A downloaded relative path that stays inside its folder (update manifests,
  # mod catalogs, mod .zip files). Refused: a leading "/", "\", ":" (drive
  # letters, NTFS streams), control characters and NUL, the characters Windows
  # file names can't hold, an empty, "." or ".." part, a part ending in "." or
  # a space (Windows drops those, so "..." or "x. " can mean something else),
  # Windows device names (CON, NUL, COM1...), and anything over 250 bytes.
  # Spaces inside a name, accents, "%", "&", "#" and "x..mp3" are fine.
  UNSAFE_PATH_CHARS = /[\x00-\x1f\x7f"*:<>?|\\]/
  DEVICE_NAME = /\A(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|\z)/i
  MAX_REL_PATH = 250
  def self.safe_rel_path?(path)
    p = path.to_s
    p = p.dup.force_encoding(Encoding::UTF_8) if p.encoding == Encoding::BINARY
    return false if p.empty? || p.bytesize > MAX_REL_PATH || !p.valid_encoding? || p.start_with?("/") || p =~ UNSAFE_PATH_CHARS
    return p.split("/", -1).none? { |part| part.empty? || part =~ /[. ]\z/ || part =~ DEVICE_NAME }
  end

  # mkdir -p / rm -r (no FileUtils in the game's Ruby). rm_tree never follows
  # a folder link into what it points at.
  def self.mkdir_p(dir)
    return if dir.nil? || dir.empty? || File.directory?(dir)
    mkdir_p(File.dirname(dir))
    Dir.mkdir(dir) unless File.directory?(dir)
  end

  # Writes path whole or not at all: the block fills a temp file that replaces
  # the target in one rename, so a crash, a full disk or an error in the block
  # leaves the old file as it was. Errors reach the caller.
  # a written file's data on disk before a rename replaces the old one;
  # best effort (the rename still swaps the file whole)
  def self.fsync(path)
    f = File.new(path, "r+b")
    f.fsync
  rescue NotImplementedError, SystemCallError
    nil
  ensure
    f.close if f && !f.closed?
  end

  def self.atomic_write(path)
    tmp = "#{path}.#{Process.pid}.tmp"
    File.open(tmp, "wb") { |f| yield f }
    File.rename(tmp, path)
    return path
  ensure
    (File.delete(tmp) if tmp && File.exist?(tmp)) rescue nil
  end

  # true when version a is newer than version b ("2.0.8" > "2.0.7", "1.10" > "1.9",
  # "1.0" == "1.0.0"); a version with no digits is never newer
  def self.newer_version?(a, b)
    x = a.to_s.scan(/\d+/).map(&:to_i)
    y = b.to_s.scan(/\d+/).map(&:to_i)
    return false if x.empty?
    n = [x.length, y.length].max
    return ((x + [0] * (n - x.length)) <=> (y + [0] * (n - y.length))) == 1
  end

  # Keeps a disk cache folder from only growing: past `keep` files, the
  # oldest half (by time) is removed. Called once per session per cache.
  def self.trim_cache_dir(dir, keep)
    return unless File.directory?(dir)
    names = Dir.children(dir)
    return if names.length <= keep   # the usual case: one listing, no file looked at
    files = names.map { |c| File.join(dir, c) }.select { |p| File.file?(p) }
    return if files.length <= keep
    files.sort_by { |p| File.mtime(p) }.first(files.length - keep / 2).each { |p| File.delete(p) rescue nil }
    log("Cache #{dir}: trimmed to #{keep / 2} files") if respond_to?(:log)
  rescue SystemCallError
    nil
  end

  def self.rm_tree(path)
    return unless File.exist?(path) || File.symlink?(path)
    if File.directory?(path) && !File.symlink?(path)
      Dir.children(path).each { |c| rm_tree(File.join(path, c)) }
      Dir.rmdir(path)
    else
      File.delete(path)
    end
  end

  # True when the player is in the overworld of a loaded save (KIF only shows
  # per-save options in that case).
  def self.in_game?
    return $scene.is_a?(Scene_Map) && !$game_switches.nil?
  end

  # The console (debug mode) and KIF_log.txt in the save folder (see
  # 010_KIF_SessionLog.rb)
  def self.log(msg)
    echoln("[KIF] #{msg}") if defined?(echoln)
    KIF::SessionLog.write(msg) if defined?(KIF::SessionLog)
  end

  # Verbose logging, for bug reports: on in debug mode, or when a file
  # named verbose.txt is in the Logs folder (or the save folder). Players get
  # the short log. Looked up once a session.
  VERBOSE_MARKER = "verbose.txt"
  # any case, and "verbose.txt.txt" (Windows hides the .txt it adds) or "verbose"
  VERBOSE_NAME = /\Averbose(\.txt)*\s*\z/i

  def self.verbose_marker_in?(dir)
    return File.directory?(dir) && Dir.children(dir).any? { |c| c =~ VERBOSE_NAME }
  rescue StandardError
    return false
  end

  def self.verbose?
    return @verbose unless @verbose.nil?
    on = begin
      $DEBUG || marker?(VERBOSE_MARKER) || verbose_marker_in?(save_dir) ||
        (defined?(KIF::Paths) && verbose_marker_in?(KIF::Paths.logs))
    rescue StandardError
      false
    end
    on = on ? true : false
    # before 000_Paths.rb is loaded the Logs folder isn't known: a "no" then isn't kept
    @verbose = on if on || defined?(KIF::Paths)
    return on
  end

  # A log line only verbose logging writes (details that help testing and
  # would only fill a player's log)
  def self.verbose(msg)
    log(msg) if verbose?
  end

  # A file that can't be read is renamed to <name>.bad, never overwritten by
  # the next save; an older .bad is kept too (the new one gets a time stamp)
  def self.set_aside(path, what, err = nil)
    dest = path + ".bad"
    dest = path + Time.now.strftime(".%Y%m%d-%H%M%S.bad") if File.exist?(dest)
    File.rename(path, dest)
    log("#{what} unreadable#{err ? " (#{err.class}: #{err.message})" : ""} - kept as #{File.basename(dest)}")
    return dest
  rescue StandardError
    return nil
  end
end

#===============================================================================
# Base-method override guard
#
# When a KIF change sits in the middle of a long base method, the overlay
# redefines the whole method (a copy of the PIF 6.8.2 code plus the KIF
# hunks). Each such copy records the CRC32 of the base file it was copied
# from. If a later PIF update changes that file, a warning is printed to the
# console (and listed by KIF.drift_report) so the copy can be re-synced.
#===============================================================================
module KIF
  @drift = []

  def self.guard_base(path, crc, what)
    full = File.join("Data/Scripts", path)
    return unless File.exist?(full)
    data = File.binread(full)
    actual = Zlib.crc32(data)
    return if actual == crc
    # the same file with other line endings (a release zip has LF, a
    # Windows checkout CRLF) is not a change
    lf = data.gsub("\r\n", "\n")
    return if Zlib.crc32(lf) == crc || Zlib.crc32(lf.gsub("\n", "\r\n")) == crc
    @drift << "#{path} (#{what}): expected CRC #{crc}, found #{actual}"
    log("BASE FILE CHANGED since port - re-check override of #{what} in #{path}")
  rescue
    nil
  end

  def self.drift_report
    return @drift.dup
  end
end
