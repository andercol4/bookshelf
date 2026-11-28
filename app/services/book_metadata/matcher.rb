module BookMetadata
  # Decides whether a search candidate is the book we asked for. Lives in the
  # service layer so every provider applies the same matching rules.
  module Matcher
    module_function

    # Titles match when equal after normalizing, or when one is a prefix of
    # the other (so "The Hobbit" matches "The Hobbit, or There and Back Again").
    # When an author is given, some candidate author must share its last name.
    def match?(candidate_title, candidate_authors, title:, author: nil)
      title_match?(candidate_title, title) && author_match?(candidate_authors, author)
    end

    def title_match?(candidate, wanted)
      a = title_key(candidate)
      b = title_key(wanted)
      return false if [a, b].any?(&:empty?)

      a == b || a.start_with?("#{b} ") || b.start_with?("#{a} ")
    end

    def author_match?(candidates, wanted)
      return true if wanted.blank?

      wanted_last = last_name(wanted)
      Array(candidates).any? { |name| last_name(name) == wanted_last }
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
