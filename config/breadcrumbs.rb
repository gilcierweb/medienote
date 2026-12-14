# Breadcrumb definitions for the authenticated area.
# Rendered by layouts/partials/_breadcrumbs with the FlyonUI markup.
crumb :dashboard do
  link t("breadcrumbs.dashboard"), dashboard_path
end

crumb :residents do
  link t("breadcrumbs.residents"), residents_path
  parent :dashboard
end

crumb :resident do |resident|
  link resident.full_name, resident_path(resident)
  parent :residents
end

crumb :new_resident do
  link t("breadcrumbs.new_resident")
  parent :residents
end

crumb :edit_resident do |resident|
  link t("breadcrumbs.edit_resident")
  parent :resident, resident
end

crumb :daily_records do
  link t("breadcrumbs.daily_records"), daily_records_path
  parent :dashboard
end

crumb :daily_record do |daily_record|
  link t("breadcrumbs.daily_record", date: l(daily_record.recorded_on))
  parent :daily_records
end

crumb :new_daily_record do
  link t("breadcrumbs.new_daily_record")
  parent :daily_records
end

crumb :edit_daily_record do |daily_record|
  link t("breadcrumbs.edit_daily_record")
  parent :daily_record, daily_record
end

crumb :devices do
  link t("breadcrumbs.devices"), devices_path
  parent :dashboard
end

crumb :audits do
  link t("breadcrumbs.audits"), audits_path
  parent :dashboard
end

crumb :audit do |audit|
  link t("breadcrumbs.audit", id: audit.id)
  parent :audits
end

crumb :incidents do
  link t("breadcrumbs.incidents"), incidents_path
end

crumb :access_logs do
  link t("breadcrumbs.access_logs"), access_logs_path
  parent :dashboard
end

crumb :users do
  link t("breadcrumbs.users"), admin_users_path
  parent :dashboard
end

crumb :user do |user|
  link user.email
  parent :users
end

crumb :new_user do
  link t("breadcrumbs.new_user")
  parent :users
end

crumb :edit_user do |user|
  link t("breadcrumbs.edit_user")
  parent :user, user
end

crumb :resident_monthly_report do |resident|
  link t("breadcrumbs.resident_monthly_report")
  parent :resident, resident
end

crumb :medication_prescriptions do |resident|
  link t("breadcrumbs.medication_prescriptions"), resident_medication_prescriptions_path(resident)
  parent :resident, resident
end

crumb :medication_prescription do |resident, prescription|
  link prescription.name
  parent :medication_prescriptions, resident
end

crumb :new_medication_prescription do |resident|
  link t("breadcrumbs.new_medication_prescription")
  parent :medication_prescriptions, resident
end

crumb :report_export do |report_export|
  link t("breadcrumbs.report_export")
  parent :resident_monthly_report, report_export.resident
end

crumb :family_members do |resident|
  link t("breadcrumbs.family_members"), resident_family_members_path(resident)
  parent :resident, resident
end

crumb :data_subject_requests do |resident|
  link t("breadcrumbs.data_subject_requests"), resident_data_subject_requests_path(resident)
  parent :resident, resident
end

crumb :data_subject_request do |resident, data_subject_request|
  link t("breadcrumbs.data_subject_request", id: data_subject_request.id)
  parent :data_subject_requests, resident
end

crumb :new_data_subject_request do |resident|
  link t("breadcrumbs.new_data_subject_request")
  parent :data_subject_requests, resident
end
