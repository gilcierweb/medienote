namespace :retention do
  desc "Shows what each retention period would anonymize or purge (read-only)"
  task report: :environment do
    puts format("%7s %11s %14s %7s", "dias", "acessos", "exportações", "auditoria")
    RetentionReport.new.rows.each do |row|
      puts format("%7d %11d %14d %7d", row.days, row.access_logs, row.report_exports, row.audits)
    end
  end
end
