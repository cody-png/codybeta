#===============================================================================
# Port debugging aid (not a KIF feature; crash text couldn't be
# copied and no errorlog.txt was found).
#
# 1. Crashes while the KIF port's scripts load: PIF's script loader
#    (Data/Scripts.rxdata, load_scripts_from_folder) shows mkxp's plain error
#    box and logs nothing. From this file on, the loader is replaced by the
#    same loader that also writes the error to KIF_errorlog.txt.
# 2. Crashes in game: PIF writes them to errorlog.txt in the save folder
#    (%APPDATA%\<game>\errorlog.txt); the same text is now also appended to
#    KIF_errorlog.txt.
# KIF_errorlog.txt is in the Logs folder (000_Paths.rb; the game folder
# itself if a crash comes before that file loads).
#===============================================================================
module KIF
  module CrashLog
    FILE = "KIF_errorlog.txt"
    MAX_BYTES = 1_000_000   # past this, the file becomes KIF_errorlog_previous.txt

    def self.write(text)
      path = defined?(KIF::Paths) ? KIF::Paths.log(FILE) : FILE
      rotate(path)
      File.open(path, "ab") do |f|
        ver = (KIF::PORT_VERSION rescue "?")
        map = ($game_map ? $game_map.map_id : "-") rescue "-"
        f.write("\r\n=================\r\n\r\n[#{Time.now}] KIF #{ver}, map #{map}\r\n")
        f.write(text.to_s)
        f.write("\r\n")
      end
    rescue
      nil
    end

    # once a session: a log that only ever grew is moved aside
    def self.rotate(path)
      return if @rotated
      @rotated = true
      return unless File.file?(path) && File.size(path) > MAX_BYTES
      old = path.sub(/\.txt\z/, "_previous.txt")
      File.delete(old) if File.exist?(old)
      File.rename(path, old)
    rescue
      nil
    end

    def self.describe(e, file = nil)
      msg = "Exception: #{e.class}\r\nMessage: #{e.message}\r\n"
      msg = "While loading script: #{file}\r\n" + msg if file
      msg += "\r\nBacktrace:\r\n" + (e.backtrace || [])[0, 25].join("\r\n")
      return msg
    end
  end
end

# Same as PIF's loader (Data/Scripts.rxdata "Main"), plus the log.
# Mod compatibility (F-CORE-09): old mods call this on Mods/ to load their
# folders. Only .rb files are run (PIF's loader ran every file, so a mod's
# images crashed it), and a folder with a mod.json is left to Mod Manager
# (it loads those itself; loading twice ran a mod twice).
def load_scripts_from_folder(path)
  return if File.file?(path + "/mod.json")   # a Mod Manager mod (see above)
  KIFScriptCache.finish if defined?(KIFScriptCache) && path.end_with?("/999_Main")   # compiled scripts (000_KIF_ScriptCache.rb)
  files   = []
  folders = []
  ignored = ['.', '..', '.git', '.idea', '.gitignore']
  Dir.foreach(path) do |f|
    next if ignored.include?(f)
    full = path + "/" + f
    if File.directory?(full)
      folders.push(f) unless File.file?(full + "/mod.json")
    elsif f =~ /\.rb\z/i
      files.push(f)
    end
  end
  files.sort!
  files.each do |f|
    # a mod script KIF's Mods loader already ran (Mods/<folder>/, 2026-10-14)
    next if defined?(KIF::Mods) && KIF::Mods.respond_to?(:loaded_file?) && KIF::Mods.loaded_file?(path + "/" + f)
    begin
      if defined?(KIFScriptCache) && KIFScriptCache.on?
        KIFScriptCache.run(path + "/" + f, f)
      else
        eval(File.open(path + "/" + f, "r") { |file| file.read }, nil, f)
      end
      # 999_Main.rb is the game itself: when it returns, the player quit
      KIF::SessionLog.finish if f == "999_Main.rb" && defined?(KIF::SessionLog)
    rescue SystemExit
      # Closing the window: mkxp raises SystemExit out of whichever engine
      # call comes next (Graphics.update, Input.update, a transition...), and
      # PIF's own at_exit only runs on Kernel#exit - this is the one place
      # every way out of the game passes through
      (KIF::SessionLog.finish rescue nil) if defined?(KIF::SessionLog)
      raise
    rescue ScriptError, StandardError, SystemStackError, NoMemoryError => e
      KIF::CrashLog.write(KIF::CrashLog.describe(e, path + "/" + f))
      if !e.is_a?(NoMemoryError) && path.tr("\\", "/") =~ %r{(?:\A|/)Mods(?:/|\z)}i
        # a broken old-style mod script is logged and skipped; it must not stop the game from starting
        KIF.log("Mod script #{path}/#{f} skipped (#{e.class}: #{e.message.to_s[0, 150]})") if KIF.respond_to?(:log)
        next
      end
      if e.is_a?(ScriptError)
        raise ScriptError.new(e.message + "\n\n(also logged in #{KIF::CrashLog::FILE})")
      end
      $!.message.sub!($!.message, traceback_report) rescue nil
      raise unless respond_to?(:raise_traceback_error, true)   # (PIF's Main defines it)
      raise_traceback_error
    end
  end
  folders.sort!
  folders.each do |folder|
    load_scripts_from_folder(path + "/" + folder)
  end
end

alias kif_crash_pbPrintException pbPrintException unless defined?(kif_crash_pbPrintException)

def pbPrintException(e)
  begin
    KIF::CrashLog.write(KIF::CrashLog.describe(e))
  rescue
    nil
  end
  kif_crash_pbPrintException(e)
end
