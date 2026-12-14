class EnforceCaseInsensitiveAllergyUniqueness < ActiveRecord::Migration[8.1]
  # The model already compares substances ignoring case; the plain unique
  # index did not, so concurrent inserts could store both spellings.
  def change
    remove_index :resident_allergies, %i[resident_id substance]
    add_index :resident_allergies, "resident_id, lower(substance)", unique: true,
                                                                  name: "index_resident_allergies_on_resident_id_and_lower_substance"
  end
end
