require "test_helper"

class BookCopiesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @book = books(:two) # no copies
  end

  test "show offers Add for each missing format, limited to that format's file types" do
    sign_in_as users(:reader)
    get book_path(@book)

    assert_select "label", text: "Add epub" do
      assert_select "input[type=file][accept='.epub']"
    end
    assert_select "label", text: "Add audiobook" do
      assert_select "input[type=file][accept='.m4b,.m4a,.mp4']"
    end
    assert_select "a[aria-label='Add to series']", text: "+ Series"
  end

  test "any signed-in user can add a missing format" do
    sign_in_as users(:reader)

    assert_difference -> { @book.book_copies.count } => 1 do
      post book_book_copies_path(@book),
           params: {
             book_copy: {
               book_format: "audiobook",
               file: fixture_file_upload("sample.m4b", "audio/x-m4b"),
             },
           }
    end

    assert_redirected_to book_path(@book)
    assert_equal "File added.", flash.notice
    assert @book.book_copies.last.file.attached?
  end

  test "add rejects a file of the wrong type for the format" do
    sign_in_as users(:reader)

    assert_no_difference -> { BookCopy.count } do
      post book_book_copies_path(@book),
           params: {
             book_copy: {
               book_format: "ereader",
               file: fixture_file_upload("sample.m4b", "audio/x-m4b"),
             },
           }
    end

    assert_equal "File must be .epub", flash.alert
  end

  test "Replace and Delete show for admins only" do
    copy = attach_epub

    sign_in_as users(:reader)
    get book_path(@book)
    assert_select "a", text: "Download Book"
    assert_select "label", text: "Replace", count: 0
    assert_select "button", text: "Delete", count: 0

    sign_in_as users(:one)
    get book_path(@book)
    assert_select "form[action=?]", book_book_copy_path(@book, copy) do
      assert_select "label", text: "Replace"
      assert_select "input[type=file][accept='.epub']"
    end
    assert_select "button", text: "Delete"
  end

  test "admin replaces a file with one of the same format" do
    copy = attach_epub
    sign_in_as users(:one)

    patch book_book_copy_path(@book, copy),
          params: { book_copy: { file: fixture_file_upload("sample_isbn.epub") } }

    assert_equal "File replaced.", flash.notice
    assert_equal "sample_isbn.epub", copy.reload.file.filename.to_s

    patch book_book_copy_path(@book, copy),
          params: { book_copy: { file: fixture_file_upload("sample.m4b", "audio/x-m4b") } }

    assert_equal "File must be .epub", flash.alert
    assert_equal "sample_isbn.epub", copy.reload.file.filename.to_s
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

    patch book_book_copy_path(@book, copy),
          params: { book_copy: { file: fixture_file_upload("sample_isbn.epub") } }
    assert_equal "Not authorized.", flash.alert
    assert_equal "sample.epub", copy.reload.file.filename.to_s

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
