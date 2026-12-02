#===============================================================================
# C-SYS-06 – Start-up downloads while the title shows (2026-12-01, PERF-BOOT)
#   Play waited for the load screen's network steps, one after another: the
#   KIF version check (~0.7 s on every start), daily PIF's settings file,
#   weekly dex.json (22.9 MB). The same GETs now start when the title opens,
#   through Windows' curl.exe without a window (as update downloads already
#   do, Updater::Win), and the load screen's steps take those answers instead
#   of asking again:
#     * the steps run as before, in the same order; only the answer to a GET
#       they make can be one fetched already;
#     * what is fetched is decided by the tests the steps use themselves
#       (updates off, pinned, file still fresh, downloads allowed); only GETs
#       without extra headers (the test code's never goes on a command line);
#     * an answer is used once, by the start-up steps only (window), and only
#       when curl got all of it and it's under MAX_AGE old; anything else and
#       the step asks as before. A download still running at Play is waited
#       for (WAIT_MAX at most, then asked as before);
#     * curl failing where the game's own request then works (a firewall that
#       blocks curl.exe) turns this off on that computer ("prefetch_off");
#     * no curl (phones, Wine, old Windows): nothing changes.
#   (Not threads: mkxp-z's HTTPLite in a second Ruby thread ended the game
#   without a word in some test starts.)
#===============================================================================
module KIF
  module Prefetch
    MAX_AGE  = 600     # seconds an answer fetched ahead stays usable
    WAIT_MAX = 10.0    # seconds Play waits for a download still running, then asks as before
    DIR      = "Cache/KIFPrefetch"
    OFF      = "prefetch_off"

    # one curl.exe download into DIR: the answer's body and its headers
    class Job
      attr_reader :url, :started

      def initialize(url, dir, n)
        u = KIF::Updater
        @url = url
        @started = Time.now
        @body = File.join(dir, "#{n}.body")
        @head = File.join(dir, "#{n}.head")
        # -q: the player's .curlrc isn't read; no -L, no --compressed: the request HTTPLite makes
        # (no quotes inside: Windows paths can't hold one, start only takes URLs without)
        cmd = "\"#{u.win_path(u::Win.curl)}\" -q -s -o \"#{u.win_path(@body)}\" -D \"#{u.win_path(@head)}\" " \
              "--connect-timeout 15 --max-time 300 \"#{url}\""
        @h, _pid = u::Win.spawn(cmd, u::Win::CREATE_NO_WINDOW)
        @code = @h ? nil : -1
      end

      def spawned?; return @code != -1; end

      def done?
        @code ||= KIF::Updater::Win.exit_code(@h) if @h
        return !@code.nil?
      end

      # seconds the download took (its files' last write)
      def took
        return [File.mtime(@body) - @started, 0.0].max
      rescue StandardError
        return 0.0
      end

      # HTTPLite's answer ({ :status, :body, :headers }) when curl got a whole one, else nil
      def answer
        return nil unless @code == 0 && File.file?(@head) && File.file?(@body)
        status = nil
        headers = {}
        File.binread(@head).split(/\r?\n/).each do |l|
          if l =~ %r{\AHTTP/[\d.]+ (\d{3})}
            status = $1.to_i   # the last answer's (after a 100 Continue)
            headers = {}
          elsif l =~ /\A([^:\s]+):\s*(.*)\z/
            headers[$1] = $2
          end
        end
        return nil unless status
        return { :status => status, :body => File.binread(@body), :headers => headers }
      end

      def dispose
        if @h
          KIF::Updater::Win.kill(@h) unless done?
          KIF::Updater::Win.close(@h)
          @h = nil
        end
        [@body, @head].each { |f| (File.delete(f) rescue nil) if File.exist?(f) }
      end
    end

    @jobs = {}
    @window = 0
    @saved = 0.0
    @stats = nil
    @failed = {}

    # seconds of network time the start-up steps didn't wait for (Updater_Startup's slow test adds it back)
    def self.saved; return @saved; end

    def self.usable?
      u = KIF::Updater
      return u.windows? && !u::Win.wine? && u::Win.curl && u.stored_choices[OFF].nil? ? true : false
    rescue StandardError
      return false
    end

    def self.dir; return KIF::Paths.writable(DIR); end

    # The title opened: the GETs the load screen's steps will make
    def self.start
      finish(false)
      @saved = 0.0
      @failed = {}
      return unless defined?(KIF::Updater) && defined?(KIF::Startup) && usable?
      d = dir
      KIF.mkdir_p(d)
      Dir.children(d).each { |f| (File.delete(File.join(d, f)) rescue nil) }   # a start that ended early
      @stats = { :jobs => 0, :used => 0, :ready => 0 }
      urls = []
      st = KIF::Startup
      # PIF's settings file and dex.json (Updater_Startup.rb: updateHttpSettingsFile / updateCustomDexFile)
      if (downloadAllowed? rescue false)
        urls << Settings::HTTP_CONFIGS_FILE_URL unless st.fresh?(Settings::HTTP_CONFIGS_FILE_PATH, st::SETTINGS_MAX_AGE)
        urls << Settings::CUSTOM_DEX_FILE_URL unless st.fresh?(Settings::CUSTOM_DEX_ENTRIES_PATH, st::DEX_MAX_AGE)
      end
      # KIF's version check (Updater.check(false)): not when updates are off or pinned, and not with the test code's header
      u = KIF::Updater
      ch = u.channel
      if ch != 2 && !u.pinned && (base = u.source(ch))
        v = u.url_for(base, u::VERSION_FILE)
        urls << v if v =~ %r{\Ahttps?://[^"\s]+\z} && u.trusted_url?(v) && u.auth_headers(v).nil?
      end
      urls.each do |url|
        job = Job.new(url, d, @stats[:jobs])
        next job.dispose unless job.spawned?   # curl didn't start
        @jobs[url] = job
        @stats[:jobs] += 1
      end
    rescue StandardError => e
      KIF.log("Start-up: downloads not fetched ahead (#{e.class}: #{e.message})")
    end

    # A GET of the start-up steps: the answer fetched ahead, else the block's (the network, as before)
    def self.get(url, headers = nil)
      res = headers.nil? ? take(url) : nil
      return res if res
      res = yield
      # curl failed, the game's own request got an answer: curl is kept out on this computer
      if @failed.delete(url) && res.is_a?(Hash) && res[:status].to_i > 0
        KIF::Updater.store_choice(OFF, Time.now.to_i)
        KIF.log("Start-up: downloads aren't fetched ahead on this computer any more (curl failed, the game's own request worked)")
      end
      return res
    end

    def self.take(url)
      return nil if @window <= 0
      job = @jobs.delete(url)
      return nil unless job
      begin
        return nil if Time.now - job.started > MAX_AGE   # too old: asked again
        ready = job.done?
        t = Time.now
        sleep 0.005 until job.done? || Time.now - t > WAIT_MAX
        res = job.answer
        unless res
          @failed[url] = true
          return nil
        end
        @saved += [job.took - (Time.now - t), 0.0].max
        if @stats
          @stats[:used] += 1
          @stats[:ready] += 1 if ready
        end
        return res
      ensure
        job.dispose
      end
    end

    def self.window
      @window += 1
      return yield
    ensure
      @window -= 1
    end

    # the start-up steps are over: what's left isn't used
    def self.finish(report = true)
      @jobs.each_value(&:dispose)
      @jobs.clear
      s = @stats
      @stats = nil
      return unless report && s && s[:jobs] > 0
      KIF.log(format("Start-up: %d of %d downloads fetched while the title showed were used (%d ready at Play, %.1f s of waiting saved)",
                     s[:used], s[:jobs], s[:ready], @saved))
    rescue StandardError => e
      KIF.log("Start-up: fetched downloads not cleared (#{e.class}: #{e.message})")
    end
  end
end

class Scene_Intro
  alias kif_pf_main main unless method_defined?(:kif_pf_main)

  def main
    KIF::Prefetch.start
    kif_pf_main
  end
end
