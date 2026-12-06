require "test_helper"

class BookCopiesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @book = books(:two) # no copies
  end

  test "show links Add for each missing format to the import modal" do
    sign_in_as users(:reader)
    get book_path(@book)

    { "ereader" => "Add epub", "audiobook" => "Add audiobook" }.each do |format, label|
      assert_select "a[data-turbo-frame=modal][href=?]",
                    new_book_book_copy_path(@book, book_format: format), text: label
    end
    assert_select "a[aria-label='Add to series']", text: "+ Series"
  end

  test "the Add modal holds the import form, limited to that format's file types" do
    sign_in_as users(:reader)
    get new_book_book_copy_path(@book, book_format: "audiobook")

    assert_select "turbo-frame#modal dialog[data-controller=modal]" do
      assert_select "h2", text: "Add audiobook"
      action = book_book_copies_path(@book, book_format: "audiobook")
      assert_select "form[action=?][data-turbo-frame=_top]", action do
        assert_select "input[type=file][name=file][accept='.m4b,.m4a,.mp4']"
      end
    end
  end

  test "adding reads the file's metadata into this book, not one found by its title" do
    sign_in_as users(:reader)

    assert_no_difference -> { Book.count } do
      assert_difference -> { @book.book_copies.count } => 1 do
        post book_book_copies_path(@book, book_format: "ereader"),
             params: { file: fixture_file_upload("sample.epub", "application/epub+zip") }
      end
    end

    assert_redirected_to book_path(@book)
    assert_equal "File added.", flash.notice
    @book.reload
    assert @book.book_copies.last.ereader?
    assert_includes @book.authors.map(&:name), "J.R.R. Tolkien"
    assert_not_equal "Fellowship of the Ring", @book.title
  end

  test "adding rejects a file of the wrong type for the format" do
    sign_in_as users(:reader)

    assert_no_difference -> { BookCopy.count } do
      post book_book_copies_path(@book, book_format: "ereader"),
           params: { file: fixture_file_upload("sample.m4b", "audio/x-m4b") }
    end

    assert_equal "File must be .epub", flash.alert
  end

  test "adding a second epub to a book is rejected" do
    attach_epub
    sign_in_as users(:reader)

    assert_no_difference -> { BookCopy.count } do
      post book_book_copies_path(@book, book_format: "ereader"),
           params: { file: fixture_file_upload("sample_isbn.epub") }
    end

    assert_equal "Book format already has a file for this book", flash.alert
  end

  test "Replace and Delete show for admins only" do
    copy = attach_epub

    sign_in_as users(:reader)
    get book_path(@book)
    assert_select "a", text: "Download Book"
    assert_select "a", text: "Replace", count: 0
    assert_select "button", text: "Delete", count: 0

    sign_in_as users(:one)
    get book_path(@book)
    assert_select "a[data-turbo-frame=modal][href=?]", edit_book_book_copy_path(@book, copy),
                  text: "Replace"
    assert_select "button", text: "Delete"

    get edit_book_book_copy_path(@book, copy)
    assert_select "dialog h2", text: "Replace epub"
    assert_select "form[action=?] input[type=file][accept='.epub']",
                  book_book_copy_path(@book, copy)
  end

  test "admin replaces a file: the new copy is imported and the old one deleted" do
    copy = attach_epub
    sign_in_as users(:one)

    patch book_book_copy_path(@book, copy),
          params: { file: fixture_file_upload("sample_isbn.epub") }

    assert_equal "File replaced.", flash.notice
    assert_not BookCopy.exists?(copy.id)
    filenames = @book.book_copies.reload.map { |c| c.file.filename.to_s }
    assert_equal ["sample_isbn.epub"], filenames
  end

  test "replacing with the wrong type keeps the old file" do
    copy = attach_epub
    sign_in_as users(:one)

    patch book_book_copy_path(@book, copy),
          params: { file: fixture_file_upload("sample.m4b", "audio/x-m4b") }

    assert_equal "File must be .epub", flash.alert
    assert BookCopy.exists?(copy.id)
  end

  test "admin deletes a file" do
    copy = attach_epub
    sign_in_as users(:one)

    assert_difference -> { BookCopy.count } => -1 do
      delete book_book_copy_path(@book, copy)
    end
    assert_redirected_to book_path(@book)
  end

  test "non-admins cannot replace or delete a file" do
    copy = attach_epub
    sign_in_as users(:reader)

    get edit_book_book_copy_path(@book, copy)
    assert_equal "Not authorized.", flash.alert

    patch book_book_copy_path(@book, copy),
          params: { file: fixture_file_upload("sample_isbn.epub") }
    assert_equal "Not authorized.", flash.alert
    assert BookCopy.exists?(copy.id)

    assert_no_difference -> { BookCopy.count } do
      delete book_book_copy_path(@book, copy)
    end
  end

  private

  def attach_epub
    @book.book_copies.create!(book_format: :ereader,
                              file: fixture_file_upload("sample.epub", "application/epub+zip"))
  end
end
