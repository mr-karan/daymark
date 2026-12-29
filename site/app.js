const byId = id => document.getElementById(id);
const themeButton = byId('theme');
const linux = /Linux/.test(navigator.platform) && !/Android/.test(navigator.userAgent);

function showShot(image, large) {
  const small = large.replace('-2560.png', '-1280.png');
  image.srcset = small + ' 1280w, ' + large + ' 2560w';
  image.src = small;
}

function applyTheme(theme) {
  document.documentElement.dataset.theme = theme;
  themeButton.textContent = theme === 'dark' ? '☼ Light' : '☾ Dark';
  themeButton.setAttribute('aria-label', 'Switch to ' + (theme === 'dark' ? 'light' : 'dark') + ' theme');
  if (byId('hero')) showShot(byId('hero').querySelector('img'), './assets/shots/daymark-' + theme + '-2560.png');
}
applyTheme(document.documentElement.dataset.theme);
themeButton.hidden = false;
themeButton.onclick = () => {
  const next = document.documentElement.dataset.theme === 'dark' ? 'light' : 'dark';
  applyTheme(next);
  try { localStorage.setItem('daymark-theme', next); } catch {}
};

if (location.protocol === 'file:') {
  for (const link of document.querySelectorAll('a[href="./docs/"]')) link.href = './docs/index.html';
}

if (byId('gallery')) {
  const platform = linux ? 'Linux' : /Mac/.test(navigator.platform) ? 'macOS' : '';
  if (platform) byId('download-link').textContent = 'Download for ' + platform;
  const choices = document.querySelectorAll('.choices a');
  const image = byId('gallery').querySelector('img');
  choices[0].setAttribute('aria-current', 'true');
  for (const choice of choices) {
    choice.onclick = event => {
      if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      for (const item of choices) item.removeAttribute('aria-current');
      choice.setAttribute('aria-current', 'true');
      showShot(image, choice.getAttribute('href'));
      image.alt = choice.dataset.caption;
      byId('gallery').querySelector('figcaption').textContent = image.alt;
    };
  }
}

function configuration(client, command, home, readOnly) {
  const args = ['mcp', '--home', home];
  if (readOnly) args.push('--read-only');
  if (client === 'codex') {
    return '[mcp_servers.daymark]\ncommand = ' + JSON.stringify(command) + '\nargs = ' + JSON.stringify(args);
  }
  if (client === 'opencode') {
    return JSON.stringify({mcp: {servers: {daymark: {type: 'local', command: [command, ...args]}}}}, null, 2);
  }
  const daymark = client === 'json' ? {command, args} : {type: 'stdio', command, args};
  return JSON.stringify({mcpServers: {daymark}}, null, 2);
}

function setupAgent(widget) {
  const tabs = [...widget.querySelectorAll('[role=tab]')];
  const bin = byId('binary');
  const workspace = byId('workspace');
  const destinations = {
    claude: '.mcp.json',
    codex: '~/.codex/config.toml',
    cursor: '.cursor/mcp.json',
    opencode: 'opencode.json',
    json: 'Generic stdio JSON for T3 Code'
  };
  if (linux) {
    bin.value = '/usr/bin/daymark';
    workspace.placeholder = '/home/you/.local/share/daymark';
  }

  function update() {
    const selected = tabs.find(tab => tab.getAttribute('aria-selected') === 'true');
    const readOnly = byId('readonly').checked;
    const home = workspace.value || workspace.placeholder;
    for (const input of [bin, workspace]) {
      const value = input.value || input.placeholder;
      input.setAttribute('aria-invalid', !value.startsWith('/') || /[\x00-\x1f\x7f]/.test(value));
    }
    const invalid = !!widget.querySelector('[aria-invalid=true]');
    byId('invalid').hidden = !invalid;
    byId('permission').hidden = readOnly;
    byId('destination').textContent = destinations[selected.id] +
      (workspace.value ? '' : ' · Replace the example workspace path before use');
    byId('snippet').textContent = invalid ? '' : configuration(selected.id, bin.value, home, readOnly);
    const mode = readOnly ? 'with --read-only' : 'with write access';
    const location = workspace.value ? JSON.stringify(home) : 'the folder containing my daymark.sqlite';
    byId('prompt').textContent = invalid ? '' :
      `Set up Daymark MCP for ${selected.textContent} ${mode}. Do not edit notes during setup.
Verify the binary ${JSON.stringify(bin.value)} with --version and locate ${location}. Ask if the workspace is unclear.
Run mcp setup --format ${selected.id} --home "<absolute workspace>"${readOnly ? ' --read-only' : ''} with that binary. Merge only the daymark entry using the client’s configuration tools.
Connect over stdio. Check tools/list for ${readOnly ? 14 : 25} tools. Call daymark_workspace_info with {} and confirm home and read_only=${readOnly}.`;
    for (const button of widget.querySelectorAll('.copy')) {
      button.disabled = invalid;
      button.textContent = 'Copy';
    }
  }

  function select(next) {
    for (const tab of tabs) {
      tab.setAttribute('aria-selected', tab === next);
      tab.tabIndex = tab === next ? 0 : -1;
    }
    byId('config').setAttribute('aria-labelledby', next.id);
    next.focus();
    update();
  }
  tabs.forEach((tab, i) => {
    tab.onclick = () => select(tab);
    tab.onkeydown = event => {
      const index = {ArrowLeft: i - 1, ArrowRight: i + 1, Home: 0, End: tabs.length - 1}[event.key];
      if (index === undefined) return;
      event.preventDefault();
      select(tabs[(index + tabs.length) % tabs.length]);
    };
  });
  widget.oninput = update;
  update();
  widget.hidden = false;
}

for (const pre of document.querySelectorAll('pre')) {
  const code = pre.querySelector('code');
  const button = document.createElement('button');
  button.type = 'button';
  button.className = 'copy';
  button.textContent = 'Copy';
  button.setAttribute('aria-live', 'polite');
  button.onclick = async () => {
    const text = code.textContent;
    let copied = false;
    try {
      await navigator.clipboard.writeText(text);
      copied = true;
    } catch {
      const selection = window.getSelection();
      selection.selectAllChildren(code);
      copied = document.execCommand('copy');
      if (copied) selection.removeAllRanges();
    }
    if (code.textContent !== text) return;
    button.textContent = copied ? 'Copied' : 'Copy selected text manually';
    setTimeout(() => { button.textContent = 'Copy'; }, 2500);
  };
  const example = document.createElement('div');
  example.className = 'example';
  pre.before(example);
  example.append(button, pre);
}
if (byId('setup')) setupAgent(byId('setup'));
