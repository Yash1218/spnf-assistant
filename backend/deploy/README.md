# Hostinger VPS deployment

- Server: `deploy@72.61.136.250`
- Directory: `/home/deploy/spnf-assistant`
- PM2 process: `spnf-api`, one instance; automatic restart at 256 MB
- Private upstream: `127.0.0.1:3100`
- Public URL: `https://spnf.dhanwardhan.tech`
- Provider: Gemini, configured through the private server `.env`
- Voice: pending a `GROQ_API_KEY`
- Publication: production mode; drafts are excluded

The backend is installed and publicly active. On 2026-09-23, HTTPS health was
verified from both the VPS and the laptop; the homepage, HTTP-to-HTTPS redirect
and draft-exclusion API response passed. Both existing sites still returned 200.
Gemini credential presence is confirmed; live generation has not been tested.
Scoped passwordless sudo setup was deferred; no additional sudo grant is needed
for the completed deployment.

## Initial hostname activation (already completed)

For reference, the initial activation command was:

```bash
sudo bash /home/deploy/spnf-assistant/deploy/activate-nginx.sh
```

The script installs only the new exact-host Nginx site, reuses the existing
`*.dhanwardhan.tech` certificate, validates Nginx before reloading, and checks
HTTPS locally. On failure it removes only its newly created SPNF configuration.
It refuses to overwrite an existing SPNF site. Other sites are not edited.

The API proxy allows 20 requests/minute per client IP with a burst of 10 and
four concurrent requests per IP. Shared Wi-Fi users share that allowance.
Request bodies allow 12 MB; the backend audio limit is 10 MB. Nginx allows
120 seconds for upstream responses. Tune limits against real usage.

## Check and maintain

```bash
pm2 status spnf-api
curl http://127.0.0.1:3100/api/health
curl https://spnf.dhanwardhan.tech/api/health
pm2 logs spnf-api --lines 30 --nostream
```

After updating backend files, run `npm ci --omit=dev --ignore-scripts`,
`npm run build-index` and `npm test` in its directory, then
`pm2 restart spnf-api`. Restart only this process. PM2 startup is already
enabled for `deploy`, and the process list has been saved with `pm2 save`.

The environment file has mode 600, inside a mode-700 deployment directory.
Do not put credentials in the repository or the PM2 config. Query-file logging
is disabled in production; process logs can still contain question text.

## Add Groq later

Edit `/home/deploy/spnf-assistant/.env` in your server terminal, add
`GROQ_API_KEY=...`, and run `pm2 restart spnf-api`. Keep `AI_PROVIDER=gemini`
to use Gemini for answers and Groq for transcription. To also switch chat,
set `AI_PROVIDER=groq` and configure a Groq chat model available to your account.
Health reports credential presence separately for chat and transcription;
this does not prove that a key or model works with the provider.

## Android client

After HTTPS activation, build/run with:

```powershell
flutter run --dart-define=API_BASE=https://spnf.dhanwardhan.tech
```

The old development APK was deliberately excluded from the server upload.
Rebuild the app with the deployed URL before distributing it.
