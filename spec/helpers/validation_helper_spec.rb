require 'rails_helper'

RSpec.describe ValidationHelper, type: :helper do
  describe '#render_form_errors' do
    it 'renders nothing without messages' do
      expect(helper.render_form_errors([])).to be_blank
      expect(helper.render_form_errors(nil)).to be_blank
    end

    it 'renders a role="alert" ul with each message' do
      html = helper.render_form_errors([ 'Nome é obrigatório', 'Endereço é obrigatório' ])

      expect(html).to have_css('ul[role="alert"]')
      expect(html).to have_css('ul.alert.alert-error')
      expect(html).to have_css('li', text: 'Nome é obrigatório')
      expect(html).to have_css('li', text: 'Endereço é obrigatório')
    end

    it 'escapes messages' do
      html = helper.render_form_errors([ '<script>alert(1)</script>' ])

      expect(html).to include('&lt;script&gt;')
      expect(html).not_to include('<script>alert(1)</script>')
    end
  end

  describe '#render_field_error' do
    it 'renders nothing when the field has no errors' do
      record = Resident.new(full_name: 'Ana')

      expect(helper.render_field_error(record, :full_name)).to be_blank
    end

    it 'renders the first error message for the field' do
      record = Resident.new
      record.valid?

      html = helper.render_field_error(record, :full_name)

      expect(html).to include(record.errors[:full_name].first)
      expect(html).to include('text-error')
    end

    it 'escapes the message' do
      record = Resident.new
      record.valid?
      message = record.errors[:full_name].first
      allow(record).to receive(:errors).and_return(ActiveModel::Errors.new(record).tap { |errors| errors.add(:full_name, '<script>x</script>') })

      expect(helper.render_field_error(record, :full_name)).to include('&lt;script&gt;')
    end
  end

  describe '#field_class' do
    it 'returns the base class when the field has no errors' do
      record = Resident.new(full_name: 'Ana')

      expect(helper.field_class(record, :full_name, 'input w-full')).to eq('input w-full')
    end

    it 'appends is-invalid when the field has errors' do
      record = Resident.new
      record.valid?

      expect(helper.field_class(record, :full_name, 'input w-full')).to eq('input w-full is-invalid')
    end
  end
end
