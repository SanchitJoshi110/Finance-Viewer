# GitHub Upload Report

Repo: Finance-Viewer (public)

## Source changes made for the public upload
Secrets were replaced with placeholders in the committed copies (your local working files kept the real values):
- `lib/config/sql_server_credentials.dart` - SQL Server password -> `YOUR_SQL_PASSWORD`
- `api_mysql/admin_config.php` - `ADMIN_API_KEY` -> `CHANGE_ME_ADMIN_API_KEY`

## Excluded from the repository (via .gitignore)
- `.claude/` (local assistant settings), `backups/`, `apk_build.log`
- `local.properties` (already ignored)

## Recommended
Rotate the SQL Server password and the admin API key if they were ever shared.
