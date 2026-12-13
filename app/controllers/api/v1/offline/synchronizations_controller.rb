class Api::V1::Offline::SynchronizationsController < Api::V1::Offline::BaseController
  MAX_MUTATIONS = 100
  MAX_INCIDENTS = 50
  MAX_TEXT_LENGTH = 10_000
  ACTIONS = %w[create_daily_record update_daily_record create_medication_administration].freeze
  BASE_MUTATION_KEYS = %w[client_mutation_id action resident_uuid client_uuid].freeze
  DAILY_RECORD_MUTATION_KEYS = %w[base_lock_version recorded_on client_created_at client_completed_at
                                 values].freeze
  MEDICATION_ADMINISTRATION_MUTATION_KEYS = %w[medication_prescription_uuid scheduled_at administered_at
                                                status reason].freeze
  MUTATION_KEYS = (BASE_MUTATION_KEYS + DAILY_RECORD_MUTATION_KEYS + MEDICATION_ADMINISTRATION_MUTATION_KEYS).freeze
  REQUIRED_DAILY_RECORD_MUTATION_KEYS = %w[recorded_on client_created_at values].freeze
  REQUIRED_MEDICATION_ADMINISTRATION_MUTATION_KEYS = %w[medication_prescription_uuid scheduled_at
                                                        administered_at status].freeze
  ADMINISTRATION_STATUSES = MedicationAdministration.statuses.keys.freeze
  VALUE_KEYS = %w[status appetite_status hydration_status hygiene_status sleep_status mood_status
                  elimination_status general_notes incident_notes diaper_count incidents].freeze
  REQUIRED_VALUE_KEYS = %w[status appetite_status hydration_status hygiene_status sleep_status mood_status
                          elimination_status incidents].freeze
  INCIDENT_KEYS = %w[client_uuid occurred_at severity description].freeze
  UUID_PATTERN = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i
  ENUMS = {
    "status" => DailyRecord.statuses.keys,
    "appetite_status" => DailyRecord.appetite_statuses.keys,
    "hydration_status" => DailyRecord.hydration_statuses.keys,
    "hygiene_status" => DailyRecord.hygiene_statuses.keys,
    "sleep_status" => DailyRecord.sleep_statuses.keys,
    "mood_status" => DailyRecord.mood_statuses.keys,
    "elimination_status" => DailyRecord.elimination_statuses.keys
  }.freeze
  SEVERITIES = DailyRecordIncident.severities.keys

  def create
    mutations = envelope_mutations
    return render_error("invalid_payload", :unprocessable_content) if mutations.nil?

    render json: { results: mutations.map { |mutation| process_mutation(mutation) } }
  end

  private

  def envelope_mutations
    raw = params[:mutations]
    return nil unless raw.is_a?(Array) && raw.size.between?(1, MAX_MUTATIONS)
    return nil unless raw.all? { |entry| entry.is_a?(ActionController::Parameters) }

    raw.map(&:to_unsafe_h)
  end

  def process_mutation(mutation)
    return rejected(mutation, "invalid_payload") unless valid_mutation?(mutation)
    return rejected(mutation, "unsupported_action") unless ACTIONS.include?(mutation["action"])

    digest = canonical_digest(mutation)
    receipt = find_receipt(mutation)
    if receipt
      return duplicate(mutation, receipt) if secure_digest_match?(receipt, digest)

      return rejected(mutation, "duplicate_mutation_payload_mismatch")
    end

    resident = Resident.find_by(public_uuid: mutation["resident_uuid"])
    return rejected(mutation, "validation_failed") if resident.nil?

    case mutation["action"]
    when "create_daily_record" then apply_create(mutation, resident, digest)
    when "update_daily_record" then apply_update(mutation, resident, digest)
    when "create_medication_administration" then apply_medication_administration(mutation, resident, digest)
    end
  rescue ActiveRecord::RecordInvalid
    rejected(mutation, "validation_failed")
  rescue ActiveRecord::RecordNotUnique
    receipt = find_receipt(mutation)
    return rejected(mutation, "validation_failed") if receipt.nil?

    secure_digest_match?(receipt, digest) ? duplicate(mutation, receipt) : rejected(mutation, "duplicate_mutation_payload_mismatch")
  end

  def apply_create(mutation, resident, digest)
    return rejected(mutation, "forbidden") unless can?(:create, DailyRecord)

    shift = Shift.current(parse_time(mutation["client_created_at"])) || Shift.active.ordered.first
    record = DailyRecord.new(resident: resident, author: current_user, client_uuid: mutation["client_uuid"],
                             shift: shift,
                             recorded_on: Date.iso8601(mutation["recorded_on"]),
                             client_created_at: Time.zone.parse(mutation["client_created_at"]),
                             client_completed_at: parse_time(mutation["client_completed_at"]),
                             synced_at: Time.current)
    assign_values(record, mutation["values"])

    DailyRecord.transaction do
      record.save!
      create_receipt(mutation, digest, daily_record: record, lock_version: record.lock_version)
    end

    applied(mutation, record.lock_version)
  end

  def apply_update(mutation, resident, digest)
    record = DailyRecord.find_by(client_uuid: mutation["client_uuid"])
    return rejected(mutation, "validation_failed") if record.nil?
    return rejected(mutation, "validation_failed") unless record.resident_id == resident.id
    return rejected(mutation, "forbidden") unless can?(:update, record)
    return rejected(mutation, "validation_failed") unless record.recorded_on.iso8601 == mutation["recorded_on"]
    return conflict(mutation, record) unless mutation["base_lock_version"] == record.lock_version

    DailyRecord.transaction do
      assign_values(record, mutation["values"])
      record.client_created_at ||= parse_time(mutation["client_created_at"])
      record.client_completed_at = parse_time(mutation["client_completed_at"])
      record.synced_at = Time.current
      record.save!
      create_receipt(mutation, digest, daily_record: record, lock_version: record.lock_version)
    end

    applied(mutation, record.lock_version)
  end

  def apply_medication_administration(mutation, resident, digest)
    return rejected(mutation, "forbidden") unless can?(:create, MedicationAdministration)

    prescription = resident.medication_prescriptions.find_by(client_uuid: mutation["medication_prescription_uuid"])
    return rejected(mutation, "validation_failed") if prescription.nil?

    administration = prescription.administrations.new(
      administered_by: current_user,
      client_uuid: mutation["client_uuid"],
      scheduled_at: Time.zone.parse(mutation["scheduled_at"]),
      administered_at: Time.zone.parse(mutation["administered_at"]),
      status: mutation["status"],
      reason: mutation["reason"]
    )

    MedicationAdministration.transaction do
      administration.save!
      create_receipt(mutation, digest, medication_administration: administration)
    end

    applied(mutation, 0)
  end

  def assign_values(record, values)
    VALUE_KEYS.each do |key|
      next if key == "incidents"

      record.public_send("#{key}=", values[key]) if values.key?(key)
    end
    record.completed_at = values["status"] == "completed" ? (record.completed_at || Time.current) : nil
    replace_incidents(record, values["incidents"])
  end

  def replace_incidents(record, incidents)
    record.daily_record_incidents.destroy_all
    incidents.each do |incident|
      record.daily_record_incidents.build(client_uuid: incident["client_uuid"],
                                          occurred_at: Time.zone.parse(incident["occurred_at"]),
                                          severity: incident["severity"],
                                          description: incident["description"])
    end
  end

  def create_receipt(mutation, digest, daily_record: nil, medication_administration: nil, lock_version: 0)
    OfflineSyncReceipt.create!(user: current_user, daily_record: daily_record,
                               medication_administration: medication_administration,
                               client_mutation_id: mutation["client_mutation_id"],
                               payload_digest: digest, status: :applied, lock_version: lock_version)
  end

  def find_receipt(mutation)
    OfflineSyncReceipt.find_by(user_id: current_user.id, client_mutation_id: mutation["client_mutation_id"])
  end

  def secure_digest_match?(receipt, digest)
    ActiveSupport::SecurityUtils.secure_compare(receipt.payload_digest, digest)
  end

  # Canonical JSON: string keys sorted at every level, no whitespace. The client must hash the same form.
  def canonical_digest(mutation)
    Digest::SHA256.hexdigest(JSON.generate(canonicalize(mutation)))
  end

  def canonicalize(value)
    case value
    when Hash
      value.transform_keys(&:to_s).sort.to_h { |key, item| [ key, canonicalize(item) ] }
    when Array
      value.map { |item| canonicalize(item) }
    else
      value
    end
  end

  def valid_mutation?(mutation)
    return false unless mutation.is_a?(Hash)
    return false unless (BASE_MUTATION_KEYS - mutation.keys).empty?
    return false unless (mutation.keys - MUTATION_KEYS).empty?
    return false unless mutation["action"].is_a?(String)
    return false unless %w[client_mutation_id resident_uuid client_uuid].all? { |key| UUID_PATTERN.match?(mutation[key].to_s) }

    case mutation["action"]
    when "create_daily_record", "update_daily_record"
      valid_daily_record_mutation?(mutation)
    when "create_medication_administration"
      valid_medication_administration_mutation?(mutation)
    else
      true
    end
  end

  def valid_daily_record_mutation?(mutation)
    return false unless (REQUIRED_DAILY_RECORD_MUTATION_KEYS - mutation.keys).empty?
    return false unless valid_date?(mutation["recorded_on"]) && valid_time?(mutation["client_created_at"])
    return false if mutation["client_completed_at"].present? && !valid_time?(mutation["client_completed_at"])
    return false if mutation["base_lock_version"].present? && !valid_lock_version?(mutation["base_lock_version"])
    return false if mutation["action"] == "update_daily_record" && mutation["base_lock_version"].nil?
    return false unless valid_values?(mutation["values"])

    mutation["values"]["status"] != "completed" || mutation["client_completed_at"].present?
  end

  def valid_medication_administration_mutation?(mutation)
    return false unless (REQUIRED_MEDICATION_ADMINISTRATION_MUTATION_KEYS - mutation.keys).empty?
    return false unless UUID_PATTERN.match?(mutation["medication_prescription_uuid"].to_s)
    return false unless valid_time?(mutation["scheduled_at"]) && valid_time?(mutation["administered_at"])
    return false unless ADMINISTRATION_STATUSES.include?(mutation["status"])
    return false unless mutation["reason"].nil? || text_within_limit?(mutation["reason"])

    true
  end

  def valid_values?(values)
    return false unless values.is_a?(Hash)
    return false unless (REQUIRED_VALUE_KEYS - values.keys).empty?
    return false unless (values.keys - VALUE_KEYS).empty?
    return false unless ENUMS.all? { |key, allowed| values[key].nil? || allowed.include?(values[key]) }
    return false unless values["incidents"].is_a?(Array) && values["incidents"].size <= MAX_INCIDENTS
    return false unless %w[general_notes incident_notes].all? { |key| values[key].nil? || text_within_limit?(values[key]) }
    return false if values.key?("diaper_count") && !values["diaper_count"].nil? && !valid_diaper_count?(values["diaper_count"])

    values["incidents"].all? { |incident| valid_incident?(incident) }
  end

  def valid_incident?(incident)
    return false unless incident.is_a?(Hash)
    return false unless incident.keys.sort == INCIDENT_KEYS.sort
    return false unless UUID_PATTERN.match?(incident["client_uuid"].to_s)
    return false unless valid_time?(incident["occurred_at"])
    return false unless SEVERITIES.include?(incident["severity"])
    return false unless incident["description"].is_a?(String) && incident["description"].length.between?(1, MAX_TEXT_LENGTH)

    true
  end

  def valid_date?(value)
    Date.iso8601(value.to_s)
    true
  rescue Date::Error
    false
  end

  def valid_time?(value)
    Time.zone.parse(value.to_s).present?
  rescue ArgumentError
    false
  end

  def valid_lock_version?(value)
    value.is_a?(Integer) && value >= 0
  end

  def valid_diaper_count?(value)
    value.is_a?(Integer) && value >= 0
  end

  def text_within_limit?(value)
    value.is_a?(String) && value.length <= MAX_TEXT_LENGTH
  end

  def parse_time(value)
    Time.zone.parse(value.to_s) if value.present?
  end

  def applied(mutation, lock_version)
    result(mutation, status: "applied", lock_version: lock_version)
  end

  def duplicate(mutation, receipt)
    result(mutation, status: "duplicate", lock_version: receipt.lock_version)
  end

  def conflict(mutation, record)
    result(mutation, status: "conflict", lock_version: record.lock_version,
                   error: error_payload("conflict"), server_record: record.offline_payload)
  end

  def rejected(mutation, code, server_record: nil)
    result(mutation, status: "rejected", lock_version: nil, error: error_payload(code), server_record: server_record)
  end

  def result(mutation, status:, lock_version:, error: nil, server_record: nil)
    {
      client_mutation_id: mutation["client_mutation_id"],
      client_uuid: mutation["client_uuid"],
      status: status,
      lock_version: lock_version,
      error: error,
      server_record: server_record
    }
  end

  def error_payload(code)
    { code: code, message: t("api.v1.offline.errors.#{code}") }
  end
end
