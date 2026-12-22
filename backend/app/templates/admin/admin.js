// 운영자 화면 공통. 화면마다 <script src="admin.js"></script> 다음에 admin.start(처음_불러올_함수)를 부른다.
const admin = {
  // 관리 API 호출: await admin.api('/admin/feature-switches', { method: 'PUT', body: { state: 'on' } })
  async api(path, { method = 'GET', body } = {}) {
    const res = await fetch('/api/v1' + path, {
      method,
      headers: { 'X-Admin-API-Key': sessionStorage.getItem('adminKey') || '', 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    if (res.status === 403) {
      sessionStorage.removeItem('adminKey');
      throw new Error('운영자 키가 올바르지 않습니다. 새로고침한 뒤 다시 입력해 주세요.');
    }
    if (res.status === 503) throw new Error('서버에 운영자 키가 설정되어 있지 않습니다.');
    const data = res.status === 204 ? null : await res.json().catch(() => null);
    if (!res.ok) throw new Error(typeof data?.detail === 'string' ? data.detail : `요청 실패 (${res.status})`);
    return data;
  },

  // 키는 이 탭에만 두고, 탭을 닫으면 사라진다.
  start(load) {
    if (sessionStorage.getItem('adminKey')) return load();
    const form = document.createElement('form');
    const label = document.createElement('label');
    label.textContent = '운영자 키 ';
    const input = document.createElement('input');
    input.type = 'password';
    input.autocomplete = 'off';
    input.required = true;
    const button = document.createElement('button');
    button.textContent = '들어가기';
    label.append(input);
    form.append(label, button);
    form.addEventListener('submit', (e) => {
      e.preventDefault();
      sessionStorage.setItem('adminKey', input.value.trim());
      form.remove();
      load();
    });
    document.body.append(form);
    input.focus();
  },
};
