# fylr-plugin-copy-user-rights

Plugin for [fylr](https://docs.fylr.io/) that copies the rights of one user to another.

It adds a tab **Copy user rights** to the user editor. There you select a source user and click **Copy rights**. The user group memberships (`_groups`) and system rights (`_system_rights`) of the source user then replace those of the user currently being edited. All other data of the edited user stays unchanged. Afterwards the page is reloaded.

> **Warning:** The existing groups and system rights of the edited user are overwritten.

## Installation

Download the latest plugin ZIP from [releases/latest/download/fylr-plugin-copy-user-rights.zip](https://github.com/programmfabrik/fylr-plugin-copy-user-rights/releases/latest/download/fylr-plugin-copy-user-rights.zip) and install it using the plugin manager in the fylr admin interface.

**Alternatively**, you can build it yourself (requires `go` and `coffee`, see the [fylr-build-plugin](https://github.com/programmfabrik/fylr-build-plugin)):

```bash
make build
```

The compiled plugin will be in the `build/` directory.

## How it works

1. `GET /api/v1/user/<source id>` and `GET /api/v1/user/<edited user id>` load both users.
2. The responses are checked, then `_groups` and `_system_rights` of the edited user are replaced by those of the source user.
3. The result is saved with `POST /api/v1/user`.

The requests use the access token of the current session, so the logged-in user needs the right to edit users.

## Development

```bash
node --test tests/copy-user-rights.test.cjs
```
