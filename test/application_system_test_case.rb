require "test_helper"
require "capybara/selenium/driver"

# shortcut: Capybara 3.40.0 resets Chrome with Storage.clearDataForOrigin(origin: "*"),
# which Chrome 158+ rejects as an invalid URL; clear the app server's origin instead.
# Remove once a Capybara release fixes it.
module ClearAppOriginOnReset
  def execute_cdp(cmd, **args)
    if cmd == "Storage.clearDataForOrigin" && args[:origin] == "*"
      origin = Capybara.current_session.server&.base_url
      super(cmd, **args, origin: origin) if origin
    else
      super
    end
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ClearAppOriginOnReset)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  # HEADED=1 bin/rails test:system shows the browser for debugging
  driven_by :selenium, using: ENV["HEADED"] ? :chrome : :headless_chrome, screen_size: [1400, 1400]
end
