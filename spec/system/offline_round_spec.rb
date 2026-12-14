require 'rails_helper'

RSpec.describe 'Offline round', type: :feature, js: true do
  let(:user) { create(:user, :nurse) }

  before do
    visit new_user_session_path
    clear_service_workers
    clear_offline_databases

    fill_in 'Email', with: user.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  after do
    if @cdp_script_id
      page.driver.browser.execute_cdp('Page.removeScriptToEvaluateOnNewDocument', identifier: @cdp_script_id)
    end
  end

  # The PWA service worker survives Capybara's cookie reset and can claim the
  # page mid-interaction; drop it and its cache between examples.
  def clear_offline_databases
    evaluate_script(<<~JS)
      (async () => {
        const databases = await indexedDB.databases();
        await Promise.all(databases.map((database) => new Promise((resolve) => {
          const request = indexedDB.deleteDatabase(database.name);
          request.onsuccess = () => resolve();
          request.onerror = () => resolve();
          request.onblocked = () => resolve();
        })));
      })()
    JS
  end

  def local_database_names
    evaluate_script(<<~JS)
      (async () => {
        const databases = await indexedDB.databases();
        return databases.map((database) => database.name).filter((name) => name.startsWith('medienote-#{user.id}-'));
      })()
    JS
  end

  def wait_for_offline_cleanup
    Timeout.timeout(Capybara.default_max_wait_time) do
      loop do
        return if local_metadata.blank?

        sleep 0.1
      end
    end
  end

  def local_metadata
    evaluate_script(<<~JS)
      (async () => {
        const name = (await indexedDB.databases()).map((database) => database.name).find((entry) => entry.startsWith('medienote-#{user.id}-'));
        if (!name) return null;
        const db = await new Promise((resolve, reject) => {
          const request = indexedDB.open(name);
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        const entries = await new Promise((resolve, reject) => {
          const request = db.transaction('metadata').objectStore('metadata').getAll();
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        db.close();
        return Object.fromEntries(entries.map(({ key, value }) => [key, value]));
      })()
    JS
  end

  def with_local_database(script)
    name = "medienote-#{user.id}-#{Device.last.device_id}"
    evaluate_script(<<~JS)
      (async () => {
        const db = await new Promise((resolve, reject) => {
          const request = indexedDB.open(#{name.to_json});
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        #{script}
      })()
    JS
  end

  it 'enables this device and keeps only the secret in IndexedDB' do
    visit devices_path
    click_button 'Habilitar este dispositivo'

    expect(page).to have_content('Dispositivo habilitado')

    metadata = local_metadata
    expect(metadata['device_secret']).to be_present
    expect(metadata['device_id']).to eq(Device.last.device_id)
    expect(Device.last.secret_digest).to eq(Device.digest(metadata['device_secret']))
  end

  it 'clears the local database on confirmed logout' do
    visit devices_path
    click_button 'Habilitar este dispositivo'
    expect(page).to have_content('Dispositivo habilitado')

    find('#profile-dropdown').click
    click_button 'Sair'

    expect(page).to have_link('Entrar')
    expect(local_database_names).to be_empty
  end

  it 'refuses to promise offline persistence when IndexedDB is unavailable' do
    visit devices_path
    result = page.driver.browser.execute_cdp('Page.addScriptToEvaluateOnNewDocument',
                                             source: 'Object.defineProperty(window, "indexedDB", { value: undefined, configurable: true });')
    @cdp_script_id = result['identifier']

    visit devices_path

    expect(page).to have_content('Armazenamento local indisponível')
    expect(Device.count).to eq(0)
  end

  it 'clears the local device after an online revocation' do
    visit devices_path
    click_button 'Habilitar este dispositivo'
    expect(page).to have_content('Dispositivo habilitado')

    visit devices_path
    click_button 'Revogar'
    find('div[role="dialog"] button[type="submit"]').click

    expect(page).to have_content('Dispositivo revogado')
    wait_for_offline_cleanup
  end

  it 'drops an expired round package but keeps the device' do
    visit devices_path
    click_button 'Habilitar este dispositivo'
    expect(page).to have_content('Dispositivo habilitado')

    with_local_database(<<~JS)
      await new Promise((resolve, reject) => {
        const transaction = db.transaction(['metadata', 'round_package'], 'readwrite');
        transaction.objectStore('metadata').put({ key: 'expires_at', value: #{1.minute.ago.iso8601.to_json} });
        transaction.objectStore('round_package').put({ id: 'expired-resident' });
        transaction.oncomplete = resolve;
        transaction.onerror = () => reject(transaction.error);
      });
      db.close();
      return true;
    JS

    visit devices_path

    package_ids = with_local_database(<<~JS)
      const records = await new Promise((resolve, reject) => {
        const request = db.transaction('round_package').objectStore('round_package').getAll();
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      db.close();
      return records.map((record) => record.id);
    JS

    expect(package_ids).to be_empty
    expect(local_metadata['device_secret']).to be_present
  end
end
