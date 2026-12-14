require 'rails_helper'

RSpec.describe Totp do
  # RFC 6238 test vectors (HMAC-SHA1, secret "12345678901234567890").
  let(:secret) { 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ' }

  it 'generates a base32 secret that decodes back' do
    generated = described_class.generate_secret

    expect(generated).to match(/\A[A-Z2-7]+\z/)
    expect(described_class.decode_base32(generated).bytesize).to eq(described_class::SECRET_BYTES)
  end

  it 'encodes base32 without padding' do
    expect(described_class.encode_base32('foobar')).to eq('MZXW6YTBOI')
  end

  it 'matches the RFC 6238 codes' do
    totp = described_class.new(secret)

    {
      59 => '287082',
      1_111_111_109 => '081804',
      1_111_111_111 => '050471',
      1_234_567_890 => '005924',
      2_000_000_000 => '279037',
      20_000_000_000 => '353130'
    }.each do |timestamp, expected|
      expect(totp.code(Time.at(timestamp))).to eq(expected)
    end
  end

  it 'verifies the current code and returns its timestep' do
    totp = described_class.new(secret)
    now = Time.at(1_234_567_890)

    expect(totp.verify(totp.code(now), at: now)).to eq(now.to_i / 30)
  end

  it 'accepts one step of drift in both directions' do
    totp = described_class.new(secret)
    now = Time.at(1_234_567_890)

    expect(totp.verify(totp.code(now - 30), at: now)).to be_present
    expect(totp.verify(totp.code(now + 30), at: now)).to be_present
    expect(totp.verify(totp.code(now - 90), at: now)).to be_nil
  end

  it 'rejects a wrong, blank or differently sized code' do
    totp = described_class.new(secret)

    expect(totp.verify('0000000')).to be_nil
    expect(totp.verify('')).to be_nil
    expect(totp.verify(nil)).to be_nil
  end

  it 'builds a provisioning URI for authenticator apps' do
    uri = described_class.new(secret).provisioning_uri(account: 'user@medienote.test', issuer: 'MedieNote')

    expect(uri).to start_with('otpauth://totp/MedieNote:user%40medienote.test?')
    expect(uri).to include('secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ')
    expect(uri).to include('issuer=MedieNote')
  end
end
