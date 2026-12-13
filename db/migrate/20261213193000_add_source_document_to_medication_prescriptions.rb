class AddSourceDocumentToMedicationPrescriptions < ActiveRecord::Migration[8.1]
  # Prescriptions recorded before the requirement have no source document, so
  # the column stays nullable; the application requires it on create until the
  # data is recreated and a contract migration can enforce it.
  def change
    add_column :medication_prescriptions, :source_document, :string
  end
end
