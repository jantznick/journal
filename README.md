# Journal

Self-hosted journaling app: magic-link auth (optional OIDC), themed AI prompts, a simple rich-text editor, optional client-side encryption, and basic AI insights/goals.

## Features (v1)

- **Auth:** magic link + 6-digit OTP (hashed tokens). Optional OIDC (Authentik etc.) linked by email.
- **Write flow:** Generate prompt (uses Settings default focus; chevron = one-time focus) → write → save.
- **Encryption (optional):** thin top banner to unlock a private key; AES-GCM in the browser; key lives in memory until logout.
- **Insights:** summarize non-private entries into bullets + a running goal list that feeds future prompts.
- **Deploy:** full `docker compose` (postgres + backend + frontend/nginx). Local dev uses Compose for Postgres only.

## Local development

```bash
# 1) Postgres, reachable from this machine only (127.0.0.1)
cp env.example .env
# set POSTGRES_PASSWORD and SESSION_SECRET (generate each with: openssl rand -hex 32)
docker compose -f docker-compose.yml -f docker-compose.dev.yml up -d postgres

# 2) Backend
cp backend/.env.example backend/.env
# put the same POSTGRES_PASSWORD in DATABASE_URL, and set SESSION_SECRET
# set SIGNUP_EMAILS to your address so you can make an account
# optional: OPENAI_API_KEY / RESEND_* / OIDC_*
cd backend && npm install && npx prisma migrate deploy && npm run dev

# 3) Frontend (another terminal)
cd frontend && npm install && npm run dev
```

Open http://localhost:5173. Without `RESEND_API_KEY`, magic codes/links are printed in the backend console.

## Full Compose deploy (home server)

```bash
cp env.example .env
# set POSTGRES_PASSWORD and SESSION_SECRET (generate each with: openssl rand -hex 32)
# set OPENAI_API_KEY, RESEND_*, FRONTEND_URL=http://your-host
# set SIGNUP_EMAILS to your address, or OIDC_*, so you can make your account
# COOKIE_SECURE=false if serving plain HTTP on the LAN
docker compose up -d --build
```

App: http://localhost (or `HTTP_PORT`). Nginx proxies `/api` to the backend.

Compose won't start until `POSTGRES_PASSWORD` and `SESSION_SECRET` are set; there are no defaults. Use hex for the password (`openssl rand -hex 32`): it goes into the database URL, where characters such as `@ : / ? # %` and `$` break the connection.

The database has no published port. To open a database prompt on the server: `docker compose exec postgres psql -U postgres -d journal`.

### Changing the database password

Postgres only reads `POSTGRES_PASSWORD` when it creates an empty database. On an existing one, changing `.env` alone locks the backend out, so change both. If you set `POSTGRES_USER` or `POSTGRES_DB`, use those names instead of `postgres` and `journal`.

1. Generate a password with `openssl rand -hex 32` and set it as `POSTGRES_PASSWORD` in `.env`. Don't recreate the containers yet.
2. Back up the database, and check that the backup lists your tables:
   ```bash
   (umask 077; docker compose exec -T postgres pg_dump -U postgres -Fc journal > ~/journal.dump)
   docker compose exec -T postgres pg_restore --list < ~/journal.dump
   ```
3. Open a database prompt with `docker compose exec postgres psql -U postgres -d journal` and run:
   ```sql
   ALTER USER postgres WITH PASSWORD 'the-new-password';
   ```
4. Recreate the containers so the backend uses the new password: `docker compose up -d`
5. Check that it connected: `docker compose logs --tail 20 backend` should show `Journal API on port 3001`.

Changing `SESSION_SECRET` is simpler: edit `.env` and run `docker compose up -d`. Everyone has to sign in again.

### Who can make an account

New accounts by email are closed unless you open them. Existing accounts can always sign in by email.

- **With OIDC:** anyone your identity provider lets into the Journal application gets an account the first time they sign in with SSO. To allow someone, give them access there (in Authentik: add them to the group bound to the application).
- **By email:** add the address to `SIGNUP_EMAILS` in `.env` (comma-separated, or `*` for anyone) and run `docker compose up -d`. They can then use **Create an account**.
- **First start without OIDC:** set `SIGNUP_EMAILS` to your own address, or nobody can get in.

### OIDC

When `OIDC_ISSUER_URL`, `OIDC_CLIENT_ID`, and `OIDC_CLIENT_SECRET` are set, login/register show **Sign in with SSO**.

- Redirect URI must match `OIDC_REDIRECT_URI` (Compose default: `http://localhost/api/auth/oidc/callback`).
- Email claim is required; accounts are linked by email across magic and OIDC.
- **Authentik Launch URL** (auto-start SSO from the Authentik apps list):  
  `https://journal.example.com/api/auth/oidc/start?redirect=1`  
  or the alias `https://journal.example.com/sso`.

### AI models

Default `OPENAI_MODEL=gpt-4o-mini` is fine for prompts and short summaries. For richer summaries later, try `gpt-4o`. Point `OPENAI_BASE_URL` at a local OpenAI-compatible server when you want offline models.

## Encryption notes

- Client derives a key with PBKDF2 (210k iterations) + AES-GCM.
- Encrypted entries show as locked placeholders until the passphrase is entered for the session.
- After unlocking a key, **Settings → Privacy** can encrypt older plain-text entries with that key (client-side, then saved via the API).
- Encrypted content is **never** sent to OpenAI for insights.

## Project layout

```
backend/     Express API, Prisma, sessions, magic + OIDC, OpenAI
frontend/    Vite React SPA (Tailwind v4)
scripts/     check-compose.sh (also runs in CI)
docker-compose.yml
docker-compose.dev.yml   local development database port
env.example
```
