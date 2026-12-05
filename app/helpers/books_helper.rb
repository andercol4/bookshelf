module BooksHelper
  # Lucide icons (ISC license), shared by the card's download rows and the format filter.
  # rubocop:disable Layout/LineLength
  FORMAT_ICON_PATHS = {
    "ereader" => [
      "M12 7v14",
      "M3 18a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1h5a4 4 0 0 1 4 4 4 4 0 0 1 4-4h5a1 1 0 0 1 1 1v13a1 1 0 0 1-1 1h-6a3 3 0 0 0-3 3 3 3 0 0 0-3-3z",
    ],
    "audiobook" => [
      "M3 14h3a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a9 9 0 0 1 18 0v7a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3",
    ],
  }.freeze
  # rubocop:enable Layout/LineLength

  # Falls back to a placeholder when there is no cover or its file is gone from storage.
  # shortcut: exist? is a file check on Disk but a request per cover on S3;
  # cache it if storage moves off disk.
  def book_cover(book, class: nil)
    css = binding.local_variable_get(:class)
    cover = book.cover_image
    if cover.attached? && cover.service.exist?(cover.key)
      image_tag(cover, alt: "Cover of #{book.title}", class: css)
    else
      # Title size scales with the placeholder's width (cqw) so it fits thumbnails and full covers.
      tag.div(class: [
                css, "@container flex items-center justify-center",
                "overflow-hidden bg-stone-300",
              ],
              role: "img", aria: { label: "No cover for #{book.title}" }) do
        tag.span(book.title, class: "p-[8cqw] text-center text-[12cqw] leading-tight " \
                                    "break-words line-clamp-5 text-stone-700")
      end
    end
  end
end
