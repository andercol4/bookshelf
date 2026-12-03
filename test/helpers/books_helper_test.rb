require "test_helper"

class BooksHelperTest < ActionView::TestCase
  setup { @book = books(:one) }

  test "shows a placeholder when there is no cover" do
    label = "No cover for #{@book.title}"
    html = Nokogiri::HTML5.fragment(book_cover(@book, class: "w-10"))
    assert_dom html, "div.w-10[role=img][aria-label=?]", label do
      assert_dom "span", text: @book.title
    end
  end

  test "shows the cover when its file is stored" do
    attach_cover
    assert_match(/<img /, book_cover(@book))
  end

  test "shows a placeholder when the cover file is missing from storage" do
    attach_cover
    @book.cover_image.service.delete(@book.cover_image.key)
    assert_match(/role="img"/, book_cover(@book))
  end

  private

  def attach_cover
    @book.cover_image.attach(io: StringIO.new("not really a png"), filename: "cover.png",
                             content_type: "image/png")
  end
end
