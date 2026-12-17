const PLACEHOLDERS = new Set([
  'change-me-in-production',
  'change-this-to-a-long-random-string',
  'dev-only-change-me',
]);

/** Session signing secret. Throws when it is missing or still an example value. */
export function sessionSecret() {
  const secret = process.env.SESSION_SECRET?.trim();
  if (!secret || PLACEHOLDERS.has(secret)) {
    throw new Error('SESSION_SECRET must be set to a random value. Generate one with: openssl rand -hex 32');
  }
  return process.env.SESSION_SECRET;
}
