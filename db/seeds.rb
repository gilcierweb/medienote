# Synthetic data for local development. Never use these credentials in production.
Faker::Config.locale = 'pt-BR'

seed_password = ENV.fetch('SEED_PASSWORD', 'ChangeMe123!')

# Shift names and hours are a starting point: they are editable rows, not a fixed enum.
shift_defaults = [
  { key: :morning, position: 0, starts_at: '07:00', ends_at: '13:00' },
  { key: :afternoon, position: 1, starts_at: '13:00', ends_at: '19:00' },
  { key: :night, position: 2, starts_at: '19:00', ends_at: '01:00' },
  { key: :dawn, position: 3, starts_at: '01:00', ends_at: '07:00' }
]

shift_defaults.each do |attributes|
  name = I18n.t("shifts.#{attributes[:key]}")
  shift = Shift.find_or_initialize_by(name: name)
  shift.position = attributes[:position] if shift.new_record?
  shift.starts_at ||= attributes[:starts_at]
  shift.ends_at ||= attributes[:ends_at]
  shift.save!
end

def seed_user(email:, full_name:, role:, password:)
  user = User.find_or_initialize_by(email: email)
  user.password = password if user.new_record?
  user.save!

  user.profile || user.build_profile
  user.profile.update!(full_name: full_name, phone: Faker::PhoneNumber.cell_phone)
  user.add_role(role) unless user.has_role?(role)
  user
end

team = Hash.new { |hash, key| hash[key] = [] }

# Canonical demo logins: admin@, manager@, nurse@ and caregiver@medienote.test.
team[:admin] << seed_user(email: 'admin@medienote.test', full_name: 'Administrador', role: :admin, password: seed_password)
team[:manager] << seed_user(email: 'manager@medienote.test', full_name: 'Gestor', role: :manager, password: seed_password)
team[:nurse] << seed_user(email: 'nurse@medienote.test', full_name: 'Enfermeiro(a)', role: :nurse, password: seed_password)
team[:caregiver] << seed_user(email: 'caregiver@medienote.test', full_name: 'Cuidador(a)', role: :caregiver, password: seed_password)

# Complete the team to 2 managers, 5 nurses and 10 caregivers in total.
{ manager: 1, nurse: 4, caregiver: 9 }.each do |role, extra|
  extra.times do |index|
    team[role] << seed_user(
      email: "#{role}#{format('%02d', index + 2)}@medienote.test",
      full_name: Faker::Name.name,
      role: role,
      password: seed_password
    )
  end
end

# 110 residents: 100 active, 6 inactive and 4 archived, each in a distinct room.
resident_statuses = Array.new(100, :active) + Array.new(6, :inactive) + Array.new(4, :archived)

residents = resident_statuses.each_with_index.map do |status, index|
  Resident.find_or_create_by!(room_number: format('%03d', 101 + index)) do |resident|
    resident.full_name = Faker::Name.name
    resident.birth_date = Faker::Number.between(from: 60, to: 99).years.ago.to_date
    resident.admission_on = Faker::Number.between(from: 15, to: 1500).days.ago.to_date
    resident.status = status
  end
end

incident_descriptions = [
  'Queda sem ferimentos aparentes',
  'Recusa alimentar no almoço',
  'Febre aferida em 38°C',
  'Agitação durante a troca',
  'Escoriação leve no cotovelo',
  'Hidratação reduzida ao longo do dia'
]

authors = team[:nurse] + team[:caregiver]
recorded_days = 14

# Daily records for the last two weeks of every active resident, mostly completed.
residents.select(&:active?).each do |resident|
  recorded_days.times do |days_ago|
    recorded_on = Date.current - days_ago
    record = DailyRecord.find_or_create_by!(resident: resident, recorded_on: recorded_on) do |daily_record|
      daily_record.author = authors.sample
      daily_record.status = rand < 0.85 ? :completed : :draft
      daily_record.completed_at = recorded_on.in_time_zone + rand(8..19).hours if daily_record.completed?
      daily_record.appetite_status = %i[not_observed good reduced poor].sample
      daily_record.hydration_status = %i[not_observed adequate reduced].sample
      daily_record.hygiene_status = %i[not_observed performed partial not_performed].sample
      daily_record.sleep_status = %i[not_observed restful interrupted sleepless].sample
      daily_record.mood_status = %i[not_observed calm anxious agitated sad].sample
      daily_record.elimination_status = %i[not_observed normal altered].sample
      daily_record.diaper_count = rand(0..5)
      daily_record.general_notes = Faker::Lorem.sentence if rand < 0.3
      daily_record.shift = Shift.active.ordered.sample
    end

    next unless record.previously_new_record? && rand < 0.1

    record.daily_record_incidents.create!(
      occurred_at: recorded_on.in_time_zone + rand(6..22).hours,
      severity: %i[low low low medium medium high].sample,
      description: incident_descriptions.sample
    )
  end
end

# Allergies and prescriptions for part of the active residents (deterministic
# gating keeps re-runs idempotent; every enrichment is guarded by its state).
allergy_substances = [ 'Penicilina', 'Dipirona', 'Látex', 'Sulfa', 'AAS' ]
medication_catalog = [
  { name: 'Losartana', dose: '50 mg', route: :oral, times: [ '08:00' ] },
  { name: 'Metformina', dose: '850 mg', route: :oral, times: [ '08:00', '20:00' ] },
  { name: 'Dipirona', dose: '500 mg', route: :oral, times: [ '06:00', '12:00', '18:00' ] },
  { name: 'Insulina NPH', dose: '10 UI', route: :subcutaneous, times: [ '07:00', '19:00' ] },
  { name: 'Omeprazol', dose: '20 mg', route: :oral, times: [ '07:00' ] }
]
administration_reasons = [ 'Recusou a medicação', 'Paciente em jejum para exame', 'Pressão arterial baixa' ]

residents.select(&:active?).each_with_index do |resident, index|
  if (index % 3).zero? && resident.allergies.empty?
    resident.allergies.create!(substance: allergy_substances.sample,
                               severity: %i[mild moderate severe].sample,
                               reaction: Faker::Lorem.word)
  end

  next unless (index % 2).zero?

  if resident.medication_prescriptions.empty?
    medication = medication_catalog.sample
    sos = (index % 10).zero?
    prescription = resident.medication_prescriptions.new(
      prescribed_by: team[:nurse].sample,
      name: medication[:name],
      dose: medication[:dose],
      route: medication[:route],
      frequency: sos ? :as_needed : :scheduled,
      high_alert: (index % 10).zero?,
      starts_on: rand(1..30).days.ago.to_date,
      source_document: 'Prescrição médica transcrita pela enfermagem'
    )
    medication[:times].each { |time| prescription.schedules.build(time_of_day: time) } unless sos
    prescription.save!
  end

  prescription = resident.medication_prescriptions.order(:id).first
  next if prescription.nil?

  prescription.update!(high_alert: true) if index % 10 == 0 && !prescription.high_alert?

  unless prescription.administrations.exists?
    time = prescription.schedules.minimum(:time_of_day)
    scheduled_at = Time.zone.yesterday.change(hour: time ? time.hour : 10, min: time ? time.min : 0)
    allergy_conflict = resident.allergies.any? { |allergy| prescription.name.downcase.include?(allergy.substance.downcase) }
    reason = if allergy_conflict
               'Prescrita após avaliação médica'
    elsif prescription.as_needed?
               'Administrada por queixa clínica'
    end
    prescription.administrations.create!(
      administered_by: team[:nurse].sample,
      scheduled_at: scheduled_at,
      administered_at: scheduled_at + (index % 4 == 0 ? 75.minutes : 10.minutes),
      status: :administered,
      reason: reason
    )
  end

  administration = prescription.administrations.order(:scheduled_at).first
  if index % 3 == 0 && !administration.second_checked?
    checker = (team[:nurse] + team[:manager]).find { |user| user != administration.administered_by }
    administration.update!(second_check_by: checker, second_checked_at: administration.administered_at + 5.minutes) if checker
  end

  if index % 4 == 2 && !prescription.administrations.exists?(status: :refused)
    prescription.administrations.create!(
      administered_by: team[:caregiver].sample,
      scheduled_at: administration.scheduled_at + 6.hours,
      administered_at: administration.scheduled_at + 6.hours + 5.minutes,
      status: :refused,
      reason: administration_reasons.sample
    )
  end

  next unless index % 7 == 0 && prescription.active?

  prescription.update!(discontinued_at: 2.days.ago, discontinued_by: team[:manager].sample,
                       discontinued_reason: 'Suspensa pela enfermagem')
end

# One registered device per clinical user, a few of them revoked.
(team[:nurse] + team[:caregiver]).each_with_index do |user, index|
  next if user.devices.exists?

  device = user.devices.create!(
    device_id: SecureRandom.uuid,
    secret: SecureRandom.hex(16),
    expires_at: 30.days.from_now,
    last_used_at: rand(1..10).days.ago
  )
  device.update!(revoked_at: 3.days.ago) if (index % 5).zero?
end

# Report exports in every state for the current month.
export_statuses = %i[pending processing completed failed completed]
residents.select(&:active?).first(export_statuses.size).each_with_index do |resident, index|
  ReportExport.find_or_create_by!(resident: resident, month: Date.current.beginning_of_month) do |export|
    export.requested_by = team[:manager].sample
    export.status = export_statuses[index]
    export.error_code = 'pdf_render_failed' if export.failed?
  end
end

puts
puts 'Seeds concluídos:'
puts "  Usuários:    #{User.count} (#{User.with_role(:manager).count} gestores, #{User.with_role(:nurse).count} enfermeiros, #{User.with_role(:caregiver).count} cuidadores)"
puts "  Residentes:  #{Resident.count} (#{Resident.active.count} ativos)"
puts "  Registros:   #{DailyRecord.count} diários, #{DailyRecordIncident.count} incidentes, #{Device.count} dispositivos"
puts "  Medicação:   #{MedicationPrescription.count} prescrições (#{MedicationPrescription.where(high_alert: true).count} alta vigilância), #{MedicationSchedule.count} horários, #{MedicationAdministration.count} administrações (#{MedicationAdministration.where.not(second_check_by_id: nil).count} duplas checagens), #{ResidentAllergy.count} alergias"
puts "  Exportações: #{ReportExport.count} relatórios"
