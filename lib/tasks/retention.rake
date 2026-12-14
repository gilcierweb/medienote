namespace :retention do
  desc "Shows the current retention configuration and what each period would affect (read-only)"
  task report: :environment do
    puts "Configuração atual (variável = valor):"
    %w[
      DATA_RETENTION_ACCESS_LOGS_DAYS
      DATA_RETENTION_REPORT_EXPORTS_DAYS
      DATA_RETENTION_AUDITS_DAYS
      DATA_SUBJECT_REQUEST_DEADLINE_DAYS
      DATA_RETENTION_LEGAL_HOLD
    ].each do |key|
      puts format("  %-38s %s", key, ENV[key].presence || "não definido")
    end

    puts
    puts "Impacto por período:"
    puts format("%7s %11s %14s %7s", "dias", "acessos", "exportações", "auditoria")
    RetentionReport.new.rows.each do |row|
      puts format("%7d %11d %14d %7d", row.days, row.access_logs, row.report_exports, row.audits)
    end
  end
end
