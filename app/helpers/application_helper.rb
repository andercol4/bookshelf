module ApplicationHelper
  # A Lucide icon (ISC license) from app/assets/images/icons, by file name; never pass user input.
  # Inlined rather than an <img> so the icon takes the surrounding text color.
  # html_safe: it's our own asset file.
  def icon(name)
    svg = Rails.root.join("app/assets/images/icons/#{name}.svg").read
    svg.sub("<svg ", '<svg class="size-4 shrink-0" aria-hidden="true" ').html_safe
  end
end
