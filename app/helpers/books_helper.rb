module BooksHelper
  # Icon file names (see ApplicationHelper#icon), keyed by book format.
  FORMAT_ICONS = { "ereader" => "book-open", "audiobook" => "headphones" }.freeze

  # What people call each format's file.
  def format_name(format)
    { "ereader" => "epub", "audiobook" => "audiobook" }.fetch(format)
  end

  # slashed adds a line through it for a missing format.
  def format_icon(format, slashed: false)
    svg = icon(FORMAT_ICONS.fetch(format))
    return svg unless slashed

    svg.to_str.sub("</svg>", %(  <path d="m2 2 20 20" />\n</svg>)).html_safe # Our own asset file.
  end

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
