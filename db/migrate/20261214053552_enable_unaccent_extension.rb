class EnableUnaccentExtension < ActiveRecord::Migration[8.1]
  # Accent-insensitive search: "Jose" finds "José".
  def change
    enable_extension "unaccent" unless extension_enabled?("unaccent")
  end
end
