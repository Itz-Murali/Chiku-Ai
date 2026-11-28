
# ============================================================
#                    Chiku AI • Version 2
# ============================================================
#
#  Developed with ❤️ by Anya
#  Special thanks to Murali for support and contributions
#
#  Support / Bug Reports:
#  Open an issue 
#
#  License:
#  This project is released under the MIT License.
#  You are free to use, modify, and distribute this code.
#
#  Credits:
#  If you use this source code or parts of it,
#  please give proper credit to the original developers.
#
#  © Team Chiku — All Rights Reserved
# ============================================================


require 'net/http'
require 'uri'
require 'digest'
require_relative '../config'

# The host comes only from server settings, never from request headers.
def webhook_url
  host = [ENV['WEBHOOK_HOST'], ENV['VERCEL_PROJECT_PRODUCTION_URL']].find { |h| h && !h.strip.empty? }
  raise 'Set the WEBHOOK_HOST env var' if host.nil?

  "https://#{host.strip.sub(/^https?:\/\//, '').chomp('/')}/api"
end

# Telegram allows 1-256 characters of A-Z a-z 0-9 _ - ; we require at least 32.
def valid_webhook_secret?(secret)
  secret.to_s.match?(/\A[A-Za-z0-9_-]{32,256}\z/)
end

# Constant-time comparison. An empty or unset expected value never matches.
def secure_match?(given, expected)
  return false if given.to_s.empty? || expected.to_s.empty?

  a = Digest::SHA256.digest(given.to_s)
  b = Digest::SHA256.digest(expected.to_s)
  a.bytes.zip(b.bytes).reduce(0) { |diff, (x, y)| diff | (x ^ y) }.zero?
end

def request_header(req, name)
  if req.respond_to?(:env) && req.env
    value = req.env["HTTP_#{name.upcase.tr('-', '_')}"]
    return value if value
  end
  return nil if req.is_a?(Struct) || !req.respond_to?(:[])

  req[name.downcase]
end

def set_webhook(our_url)
  raise 'WEBHOOK_SECRET is missing or invalid' unless valid_webhook_secret?(WEBHOOK_SECRET)

  Net::HTTP.post_form(
    URI("https://api.telegram.org/bot#{TOKEN}/setWebhook"),
    'url'             => our_url,
    'secret_token'    => WEBHOOK_SECRET,
    'allowed_updates' => '["message","my_chat_member","callback_query"]'
  ).body
end

def get_webhook_info
  uri = URI("https://api.telegram.org/bot#{TOKEN}/getWebhookInfo")
  response = Net::HTTP.get_response(uri)
  response.is_a?(Net::HTTPSuccess) ? JSON.parse(response.body) : nil
end

def delete_webhook
  uri = URI("https://api.telegram.org/bot#{TOKEN}/deleteWebhook")
  response = Net::HTTP.get_response(uri)
  response.is_a?(Net::HTTPSuccess) ? JSON.parse(response.body) : nil
end
