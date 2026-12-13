require 'rails_helper'

RSpec.describe AuditsHelper, type: :helper do
  describe '#audit_action_badge_class' do
    it 'maps the audit action to a badge class' do
      expect(helper.audit_action_badge_class(instance_double(Audited::Audit, action: 'create'))).to eq('badge-success')
      expect(helper.audit_action_badge_class(instance_double(Audited::Audit, action: 'update'))).to eq('badge-info')
      expect(helper.audit_action_badge_class(instance_double(Audited::Audit, action: 'destroy'))).to eq('badge-error')
    end
  end

  describe '#audit_action_label' do
    it 'translates the audit action' do
      expect(helper.audit_action_label(instance_double(Audited::Audit, action: 'update'))).to eq('Alteração')
    end
  end
end
