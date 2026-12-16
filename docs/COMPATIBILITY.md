# Compatibility notes

## Target layout

- Admin: `resources/views/layouts/admin.blade.php`
- Client: `resources/views/templates/wrapper.blade.php`
- Admin layout must include the legacy `skin-blue` class.
- Client wrapper must include the legacy `$asset->js('main.js')` entry point.

These checks identify the expected Pterodactyl 1.x layout family. They do not guarantee that a customized fork has identical markup or visual behavior. The CSS is deliberately an external stylesheet so it does not require editing React source files or rebuilding hashed frontend assets.

## What the installer changes

1. Copies `theme/theme.css` to `public/themes/xspedia-comic/theme.css`.
2. Adds one marked stylesheet link before `</head>` in the admin and client Blade layouts.
3. Saves the first pre-install copies under `storage/app/xspedia-comic-backup/`.
4. Clears compiled Blade views.

No PHP application logic, route, database migration, environment file, credential, or Wings configuration is modified.
