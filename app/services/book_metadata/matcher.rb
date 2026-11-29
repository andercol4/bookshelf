module BookMetadata
  # Decides whether a search candidate is the book we asked for, and how good
  # a match it is. Lives in the service layer so every provider applies the
  # same rules.
  #
  # Titles are compared whole (after cleaning and normalizing), never by
  # prefix, so "Dune" does not match "Dune Messiah" and "The Way of Kings"
  # does not match "The Way of Kings, Part One". A subtitle on only one side
  # is tolerated ("Mistborn" vs "Mistborn: The Final Empire"); two different
  # subtitles are not.
  module Matcher
    module_function

    SAME_TITLE = 3
    SAME_MAIN_TITLE = 2
    SAME_FULL_AUTHOR = 1
    SAME_AUTHOR_LAST_NAME = 0
    NAME_LIST_SEPARATOR = /\s*[,;&]\s*|\s+and\s+/

    # Returns nil when the candidate is not the requested book, otherwise a
    # score where higher means a closer match.
    def score(candidate_title, candidate_subtitle, candidate_authors, title:, author: nil)
      author_points = author_score(candidate_authors, author)
      return nil unless author_points

      title_points = title_score(candidate_title, candidate_subtitle, title)
      return nil unless title_points

      title_points + author_points
    end

    def title_score(candidate_title, candidate_subtitle, wanted)
      wanted_main, wanted_sub = Title.split(wanted)
      candidate_main, candidate_sub = Title.split(candidate_title)
      candidate_sub ||= Title.clean(candidate_subtitle).presence

      main = title_key(wanted_main)
      return nil if main.empty?
      return nil unless title_key(candidate_main) == main
      return SAME_TITLE if normalize(candidate_sub) == normalize(wanted_sub)

      # A subtitle on only one side is fine; two different ones are not.
      one_sided = [candidate_sub, wanted_sub].include?(nil)
      SAME_MAIN_TITLE if one_sided
    end

    # Some candidate author must share the wanted author's last name; sharing
    # the whole name scores higher. No wanted author means no constraint.
    def author_score(candidates, wanted)
      wanted_name = primary_author(wanted)
      return SAME_AUTHOR_LAST_NAME if wanted_name.nil?

      names = Array(candidates).filter_map { |name| primary_author(name) }
      same_full_name = names.map { |name| normalize(name) }.include?(normalize(wanted_name))
      return SAME_FULL_AUTHOR if same_full_name

      same_last_name = names.map { |name| last_name(name) }.include?(last_name(wanted_name))
      SAME_AUTHOR_LAST_NAME if same_last_name
    end

    # The first person named, as "First Last". Handles "Last, First" and
    # strings that list several people ("Author, Narrator", "A & B").
    def primary_author(name)
      text = name.to_s.squish
      return nil if text.empty?

      last, rest = text.split(/\s*,\s*/, 2)
      # A single word before the comma means "Last, First".
      last_first = rest && !last.include?(" ")
      return "#{rest.split(NAME_LIST_SEPARATOR).first} #{last}" if last_first

      text.split(NAME_LIST_SEPARATOR).first
    end

    def normalize(text)
      text.to_s.unicode_normalize(:nfkd).gsub(/\p{Mn}/, "").downcase.gsub(/[^a-z0-9]+/, " ").strip
    end

    # Ignores a leading article so "Fellowship of the Ring" matches
    # "The Fellowship of the Ring".
    def title_key(title)
      normalize(title).sub(/\A(the|a|an) /, "")
    end

    def last_name(name)
      normalize(name).split.last
    end
  end
end
