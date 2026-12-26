#===============================================================================
# Glossary – as a picker: the same lists and search, for one kind of name.
#   KIF::Glossary.pick(:abilities) -> :INTIMIDATE, or nil when closed
#===============================================================================
module KIF
  module Glossary
    class Picker < Screen
      attr_reader :picked

      def initialize(kind)
        super()
        @only = @kind = G::KINDS.index(kind)
      end

      def tick
        ret = super
        @kind = @only
        return @picked ? :close : ret
      end

      def turn(_by); end

      def open_row(i)
        return pbPlayBuzzerSE unless rows[i]
        pbPlayDecisionSE
        @picked = rows[i][0].id
      end

      def keep(_picks); open_row(index); end

      def keeps?(_picks); return false; end

      # only this kind, whatever else the words could be
      def type(text)
        super
        @found = G.search(text, 400).flatten.select { |e| e.kind == kind }.uniq.first(MAX_FOUND).map { |e| [e] }
        @more = false
        draw
      end

      def hints(picks, *_args)
        return (picks ? [[k(Input::USE), _INTL("Choose")]] : []) + [[k(Input::SPECIAL), _INTL("Search")], [k(Input::BACK), _INTL("Back")]]
      end
    end

    def self.pick(kind)
      ret = nil
      pbFadeOutIn do
        screen = Picker.new(kind)
        screen.main
        ret = screen.picked
      end
      return ret
    end
  end
end
