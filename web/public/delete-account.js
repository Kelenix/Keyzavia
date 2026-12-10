// Account deletion from the web, the page Google Play links to (ADR-054): the e-mail code proves
// the address (an unknown address gets the same answer, so the page tells nobody who has an
// account), then the account-delete function erases the account. The session lives only in this
// page's memory.
const { supabaseUrl, anonKey } = window.__KEYZAVIA__;
let email = '';
let accessToken = '';

const show = (step) => {
  for (const section of document.querySelectorAll('[data-step]')) section.hidden = section.dataset.step !== step;
  say(null);
};
const say = (message) => {
  for (const p of document.querySelectorAll('[data-message]')) p.hidden = p.dataset.message !== message;
};

async function post(path, body, token) {
  const res = await fetch(`${supabaseUrl}${path}`, {
    method: 'POST',
    headers: { apikey: anonKey, 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
    body: JSON.stringify(body),
  });
  return { status: res.status, json: await res.json().catch(() => null) };
}

/** Runs [action] with [button] disabled; a network failure shows the generic error. */
async function busy(button, action) {
  button.disabled = true;
  try {
    await action();
  } catch {
    say('error');
  } finally {
    button.disabled = false;
  }
}

document.getElementById('email-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  busy(form.querySelector('button'), async () => {
    email = form.email.value.trim().toLowerCase();
    const { status } = await post('/auth/v1/otp', { email, create_user: false });
    if (status === 429) return say('wait');
    if (status >= 500) return say('error');
    show('code');
  });
});

document.getElementById('code-form').addEventListener('submit', (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  busy(form.querySelector('button'), async () => {
    const { status, json } = await post('/auth/v1/verify', { type: 'email', email, token: form.token.value.trim() });
    if (status === 429) return say('wait');
    if (status !== 200 || !json?.access_token) return say('wrong-code');
    accessToken = json.access_token;
    show('confirm');
  });
});

document.getElementById('delete').addEventListener('click', (event) => {
  busy(event.currentTarget, async () => {
    const { status } = await post('/functions/v1/account-delete', {}, accessToken);
    if (status === 200) {
      accessToken = '';
      return show('done');
    }
    say(status === 403 ? 'admin' : 'error');
  });
});
