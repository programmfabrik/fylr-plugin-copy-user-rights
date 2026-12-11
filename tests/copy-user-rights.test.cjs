const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const source = path.join(__dirname, '../webfrontend/CopyUserCopyRights.coffee');
const script = execFileSync('coffee', ['-bp', source], { encoding: 'utf8' });

function setup(fetch) {
  let Plugin;
  let button;
  const notices = [];
  function UserPlugin() {}
  function Form() {}
  Form.prototype.start = function () {};
  Form.prototype.getFieldsByName = () => [{ getValue: () => ({ user: { _id: 15 } }) }];
  const context = {
    ez5: { UserPlugin, session: { token: 'test-token' } },
    User: { plugins: { registerPlugin: plugin => { Plugin = plugin; } } },
    UserGroupSelector: function () {},
    AclWhoManager: function () {},
    CUI: {
      Form,
      Button: function (options) { button = options; },
      Icon: function () {},
      VerticalLayout: function () {},
      toaster: options => notices.push(options.text),
    },
    $$: key => key,
    console: { error() {} },
    fetch,
    Promise,
    encodeURIComponent,
  };
  vm.runInNewContext(script, context);
  const plugin = new Plugin();
  plugin.opts = { user: { id: 42 } };
  plugin.getTabs([]);
  return { button, notices };
}

function response(data, status = 200) {
  return { ok: status >= 200 && status < 300, status, json: () => Promise.resolve(data) };
}

test('posts the target with the source groups and system rights after both GETs', async () => {
  const source = [{ user: { _id: 15 }, _groups: [{ group: { _id: 1 } }], _system_rights: { read: true } }];
  const target = [{ user: { _id: 42, login: 'target' }, _groups: [], _system_rights: {}, _acl: ['keep'] }];
  const requests = [];
  const { button, notices } = setup((url, options) => {
    requests.push({ url, options });
    if (url.endsWith('/15')) return Promise.resolve(response(source));
    if (url.endsWith('/42')) return Promise.resolve(response(target));
    return Promise.resolve(response(null));
  });

  await button.onClick();
  assert.deepEqual(requests.map(request => request.url), ['/api/v1/user/15', '/api/v1/user/42', '/api/v1/user/123']);
  const post = requests[2].options;
  assert.equal(post.method, 'POST');
  assert.equal(post.headers.Authorization, 'Bearer test-token');
  assert.equal(post.headers['Content-Type'], 'application/json');
  assert.deepEqual(JSON.parse(post.body), [{ ...target[0], _groups: source[0]._groups, _system_rights: source[0]._system_rights }]);
  assert.deepEqual(target[0]._groups, []);
  assert.equal(notices.at(-1), 'copyuserrightsbutton.copied');
});

test('does not post if the source response lacks rights', async () => {
  const requests = [];
  const { button, notices } = setup((url) => {
    requests.push(url);
    return Promise.resolve(response([{ user: { _id: url.endsWith('/15') ? 15 : 42 } }]));
  });

  await button.onClick();
  assert.equal(requests.length, 2);
  assert.equal(notices.at(-1), 'copyuserrightsbutton.error');
});

test('reports POST failures without reporting success', async () => {
  const { button, notices } = setup((url) => {
    if (url.endsWith('/15')) return Promise.resolve(response([{ user: { _id: 15 }, _groups: [], _system_rights: {} }]));
    if (url.endsWith('/42')) return Promise.resolve(response([{ user: { _id: 42 } }]));
    return Promise.resolve(response(null, 400));
  });

  await button.onClick();
  assert.deepEqual(notices, ['copyuserrightsbutton.error']);
});
