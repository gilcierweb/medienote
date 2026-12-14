require 'rails_helper'

RSpec.describe 'Offline draft sync', type: :feature, js: true do
  let(:user) { create(:user, :nurse) }
  let(:resident) { create(:resident, full_name: 'Offline Synthetic') }

  before do
    visit new_user_session_path
    clear_service_workers
    clear_offline_databases
    create(:shift, name: 'Manhã', position: 0)

    fill_in 'Email', with: user.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')

    visit devices_path
    click_button 'Habilitar este dispositivo'
    expect(page).to have_content('Dispositivo habilitado')
  end

  def clear_offline_databases
    evaluate_script(<<~JS)
      (async () => {
        const databases = await indexedDB.databases();
        await Promise.all(databases.filter((database) => database.name.startsWith('medienote-#{user.id}-')).map((database) => new Promise((resolve) => {
          const request = indexedDB.deleteDatabase(database.name);
          request.onsuccess = () => resolve();
          request.onerror = () => resolve();
          request.onblocked = () => resolve();
        })));
      })()
    JS
  end

  def go_offline
    execute_script(<<~JS)
      Object.defineProperty(navigator, 'onLine', { get: () => false, configurable: true });
      window.dispatchEvent(new Event('offline'));
    JS
  end

  def go_online
    execute_script(<<~JS)
      Object.defineProperty(navigator, 'onLine', { get: () => true, configurable: true });
      window.dispatchEvent(new Event('online'));
    JS
  end

  def outbox_size
    evaluate_script(<<~JS)
      (async () => {
        const name = (await indexedDB.databases()).map((db) => db.name).find((entry) => entry.startsWith('medienote-#{user.id}-'));
        if (!name) return 0;
        const db = await new Promise((resolve, reject) => {
          const request = indexedDB.open(name);
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        const count = await new Promise((resolve, reject) => {
          const request = db.transaction('outbox').objectStore('outbox').count();
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        db.close();
        return count;
      })()
    JS
  end

  def seed_outbox(entry)
    evaluate_script(<<~JS)
      (async () => {
        const name = (await indexedDB.databases()).map((db) => db.name).find((entry) => entry.startsWith('medienote-#{user.id}-'));
        const db = await new Promise((resolve, reject) => {
          const request = indexedDB.open(name);
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        await new Promise((resolve, reject) => {
          const transaction = db.transaction('outbox', 'readwrite');
          transaction.objectStore('outbox').put(#{entry.to_json});
          transaction.oncomplete = () => resolve();
          transaction.onerror = () => reject(transaction.error);
        });
        db.close();
        return true;
      })()
    JS
  end

  it 'keeps a draft in IndexedDB and syncs it when back online' do
    visit new_daily_record_path(resident: resident.public_uuid)
    go_offline

    select 'Bom', from: 'daily_record_appetite_status'
    select 'Calmo', from: 'daily_record_mood_status'
    fill_in 'daily_record_general_notes', with: 'Rascunho offline'
    find('button[name="commit"][value="save"]').click

    expect(page).to have_content('Rascunho salvo neste dispositivo')

    fill_in 'daily_record_general_notes', with: 'Rascunho offline editado'
    find('button[name="commit"][value="save"]').click

    expect(page).to have_content('Rascunho salvo neste dispositivo')
    expect(outbox_size).to eq(1)
    expect(DailyRecord.count).to eq(0)

    go_online
    click_button 'Sincronizar'

    expect(page).to have_content('Sincronização concluída')
    expect(outbox_size).to eq(0)
    expect(DailyRecord.count).to eq(1)
    expect(DailyRecord.last.general_notes).to eq('Rascunho offline editado')
    expect(DailyRecord.last.author).to eq(user)
  end

  it 'shows a conflict and lets the user keep the server version' do
    record = create(:daily_record, resident: resident, recorded_on: Date.current, author: user)
    record.update!(mood_status: :sad)

    visit devices_path
    seed_outbox(
      id: record.client_uuid,
      state: 'unsynced',
      attempts: 0,
      mutation: {
        client_mutation_id: SecureRandom.uuid,
        action: 'update_daily_record',
        resident_uuid: resident.public_uuid,
        client_uuid: record.client_uuid,
        base_lock_version: 0,
        recorded_on: Date.current.iso8601,
        client_created_at: Time.current.iso8601,
        values: values_for(mood_status: 'calm')
      }
    )

    click_button 'Sincronizar'

    expect(page).to have_content('Conflito no registro')
    expect(page).to have_content('Local:')
    expect(page).to have_content('Servidor:')

    click_button 'Manter versão do servidor'

    expect(page).to have_no_content('Conflito no registro')
    expect(outbox_size).to eq(0)
    expect(record.reload.mood_status).to eq('sad')
  end

  it 'queues a medication administration offline and syncs it' do
    prescription = create(:medication_prescription, resident: resident)

    visit resident_medication_prescription_path(resident, prescription)
    go_offline

    expect(page).to have_css("form[data-controller='offline-queue']")
    expect(find("input[name='medication_administration[scheduled_at]']").value).to be_present
    expect(evaluate_script('navigator.onLine')).to be(false)

    click_button 'Registrar'

    expect(page).to have_content('Rascunho salvo neste dispositivo')
    expect(outbox_size).to eq(1)
    expect(MedicationAdministration.count).to eq(0)

    go_online
    visit devices_path
    click_button 'Sincronizar'

    expect(page).to have_content('Sincronização concluída')
    expect(outbox_size).to eq(0)
    expect(MedicationAdministration.count).to eq(1)
    expect(MedicationAdministration.last.administered_by).to eq(user)
  end

  def values_for(overrides = {})
    { status: 'draft', appetite_status: 'good', hydration_status: 'adequate', hygiene_status: 'performed',
      sleep_status: 'restful', mood_status: 'calm', elimination_status: 'normal', incidents: [] }.merge(overrides)
  end
end
