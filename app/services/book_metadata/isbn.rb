module BookMetadata
  module Isbn
    module_function

    # Returns a bare ISBN-10 or ISBN-13 string (digits, plus a trailing X for
    # ISBN-10), or nil if the value isn't a valid ISBN.
    #   normalize("urn:isbn:978-0-261-10235-4") # => "9780261102354"
    def normalize(value)
      candidate = value.to_s.sub(/\Aurn:isbn:/i, "").gsub(/[\s-]/, "").upcase
      candidate if valid?(candidate)
    end

    def valid?(candidate)
      case candidate
      when /\A\d{9}[\dX]\z/ then isbn10_checksum_ok?(candidate)
      when /\A97[89]\d{10}\z/ then isbn13_checksum_ok?(candidate)
      else false
      end
    end

    def isbn10_checksum_ok?(isbn)
      sum = isbn.chars.each_with_index.sum do |char, index|
        digit = char == "X" ? 10 : char.to_i
        digit * (10 - index)
      end
      (sum % 11).zero?
    end

    def isbn13_checksum_ok?(isbn)
      sum = isbn.chars.each_with_index.sum { |char, index| char.to_i * (index.even? ? 1 : 3) }
      (sum % 10).zero?
    end
  end
end
