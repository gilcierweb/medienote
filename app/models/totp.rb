# RFC 6238 TOTP with RFC 4648 base32, built on the standard library so the
# app does not need an extra dependency for the second factor.
class Totp
  DIGITS = 6
  PERIOD = 30
  SECRET_BYTES = 20
  DRIFT = 1
  ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"

  attr_reader :secret

  def self.generate_secret
    encode_base32(SecureRandom.random_bytes(SECRET_BYTES))
  end

  def self.encode_base32(bytes)
    bits = bytes.unpack1("B*")
    bits += "0" * ((5 - (bits.length % 5)) % 5)
    bits.scan(/.{5}/).map { |chunk| ALPHABET[chunk.to_i(2)] }.join
  end

  def self.decode_base32(string)
    bits = string.to_s.upcase.delete("= ").chars.map do |char|
      index = ALPHABET.index(char)
      raise ArgumentError, "invalid base32 character: #{char}" if index.nil?

      index.to_s(2).rjust(5, "0")
    end.join
    [ bits[0, bits.length - (bits.length % 8)] ].pack("B*")
  end

  def initialize(secret)
    @secret = secret
  end

  def code(at = Time.current)
    generate(timestep(at))
  end

  # Returns the matched timestep so the caller can reject replays, or nil.
  def verify(code, at: Time.current)
    code = code.to_s.strip
    return if code.empty?

    (-DRIFT..DRIFT).each do |offset|
      step = timestep(at) + offset
      return step if secure_compare(generate(step), code)
    end
    nil
  end

  def provisioning_uri(account:, issuer:)
    query = URI.encode_www_form(secret: secret, issuer: issuer, digits: DIGITS, period: PERIOD)
    "otpauth://totp/#{CGI.escape(issuer)}:#{CGI.escape(account)}?#{query}"
  end

  private

  def timestep(at)
    at.to_i / PERIOD
  end

  def generate(step)
    digest = OpenSSL::HMAC.digest("SHA1", self.class.decode_base32(secret), [ step ].pack("Q>"))
    offset = digest.getbyte(-1) & 0x0f
    binary = digest.byteslice(offset, 4).unpack1("N") & 0x7fffffff
    (binary % 10**DIGITS).to_s.rjust(DIGITS, "0")
  end

  def secure_compare(expected, given)
    return false unless expected.bytesize == given.bytesize

    OpenSSL.fixed_length_secure_compare(expected, given)
  end
end
