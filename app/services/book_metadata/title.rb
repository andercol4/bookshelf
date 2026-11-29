module BookMetadata
  # Cleans titles as they come out of ebook and audiobook files, and splits
  # them into a main title and subtitle.
  module Title
    module_function

    # Bracketed notes about the file rather than the work:
    # "(Unabridged)", "[Dramatized Adaptation]", "(The Stormlight Archive #1)".
    BRACKETED = /\s*(\([^()]*\)|\[[^\[\]]*\])/
    # A trailing "Unabridged" / "Abridged Edition" / "Unabridged Audiobook".
    EDITION_NOTE = /[\s:,\-–—]*\b(un)?abridged(\s+(edition|audiobook))?\s*\z/i
    # A trailing ": A Novel" / " - A Novel" (needs a separator, so
    # "Writing a Novel" is left alone).
    NOVEL_NOTE = /\s*(:|\s[-–—]|,)\s*a novel\s*\z/i
    # "Main: Subtitle", "Main - Subtitle", "Main, or Alternate Title".
    SUBTITLE_SEPARATOR = /\s*:\s*|\s+[-–—]\s+|,\s+or,?\s+/i
    TRAILING_PUNCTUATION = /[\s:,\-–—]+\z/

    def clean(title)
      title.to_s.unicode_normalize(:nfkc).
        gsub(BRACKETED, " ").
        sub(EDITION_NOTE, "").
        sub(NOVEL_NOTE, "").
        squish.
        sub(TRAILING_PUNCTUATION, "")
    end

    # Returns [main_title, subtitle_or_nil] for a cleaned title.
    def split(title)
      main, subtitle = clean(title).split(SUBTITLE_SEPARATOR, 2)
      [main.to_s, subtitle.presence]
    end
  end
end
