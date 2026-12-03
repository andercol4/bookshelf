module BooksHelper
  # Falls back to a placeholder when there is no cover or its file is gone from storage.
  # shortcut: exist? is a file check on Disk but a request per cover on S3;
  # cache it if storage moves off disk.
  def book_cover(book, class: nil)
    css = binding.local_variable_get(:class)
    cover = book.cover_image
    if cover.attached? && cover.service.exist?(cover.key)
      image_tag(cover, alt: "Cover of #{book.title}", class: css)
    else
      tag.div(class: [css, "bg-stone-200"], role: "img",
              aria: { label: "No cover for #{book.title}" })
    end
  end
end
