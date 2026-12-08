# frozen_string_literal: true

require 'capybara/selenium/driver'

# Chrome 158 rejects the '*' origin that Capybara 3.40.0 passes to
# Storage.clearDataForOrigin when it resets the browser between tests, so every
# browser test errors with "invalid argument: * is not a valid URL".
# Same fallback as Capybara's unreleased fix (teamcapybara/capybara master):
# clear all cookies, then local storage for the app's own origin.
# Delete this file once a Capybara release after 3.40.0 includes that fix.
module CapybaraChromeResetOrigin
  private

  def execute_cdp(cmd, params = {})
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    raise unless cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies')
    return unless params[:storageTypes].to_s.include?('local_storage')

    app_origins.each { |origin| super('Storage.clearDataForOrigin', origin: origin, storageTypes: 'local_storage') }
  end

  def app_origins
    urls = [Capybara.app_host]
    urls << Capybara.current_session.server&.base_url if Capybara.current_session.respond_to?(:server)
    urls.compact.filter_map do |url|
      uri = URI.parse(url)
      "#{uri.scheme}://#{uri.host}#{":#{uri.port}" if uri.port && uri.port != uri.default_port}" if uri.host
    end.uniq
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeResetOrigin)
