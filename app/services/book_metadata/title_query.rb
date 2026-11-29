module BookMetadata
  # A provider-agnostic title/author search. Providers send each of
  # #search_titles to their API in turn and use #best_match to choose among
  # the records that come back, so every provider searches and matches the
  # same way.
  class TitleQuery
    # What a provider extracts from one of its records for matching.
    # popularity is optional (e.g. edition count) and only breaks ties
    # between equally good matches, which favours a catalog's main record over
    # its thin duplicates.
    Candidate = Data.define(:title, :subtitle, :authors, :popularity) do
      def initialize(title:, authors:, subtitle: nil, popularity: 0)
        super(title:, subtitle:, authors:, popularity: popularity.to_i)
      end
    end

    attr_reader :title, :author

    def initialize(title:, author: nil)
      @title = Title.clean(title)
      @author = Matcher.primary_author(author)
    end

    def searchable?
      title.present?
    end

    # Most specific first: the cleaned title, then the main title alone when
    # there is a subtitle (catalogs often store subtitles separately, or not
    # at all).
    def search_titles
      main, subtitle = Title.split(title)
      [title, (main if subtitle)].compact.uniq
    end

    # Returns the record that best matches, or nil if none match. Equal
    # scores go to the more popular record, then to the provider's own
    # (relevance) order. The block maps a record to a Candidate.
    def best_match(records)
      ranked = records.each_with_index.filter_map do |record, index|
        candidate = yield(record)
        score = Matcher.score(candidate.title, candidate.subtitle, candidate.authors, title:,
                                                                                      author:)
        [record, [-score, -candidate.popularity, index]] if score
      end
      ranked.min_by(&:last)&.first
    end
  end
end
