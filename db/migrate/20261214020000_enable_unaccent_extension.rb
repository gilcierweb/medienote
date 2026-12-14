class EnableUnaccentExtension < ActiveRecord::Migration[8.1]
  # Accent-insensitive search: "Jose" finds "José".
  def change
    enable_extension "unaccent"
  end
end
