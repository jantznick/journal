/**
 * Who may make an account by email. SIGNUP_EMAILS is a comma-separated list of
 * addresses, or * for anyone. Empty (the default) means nobody: new accounts
 * then come only from the OIDC login, where the identity provider decides.
 * People who already have an account can always sign in by email.
 */
function allowedEmails() {
  return (process.env.SIGNUP_EMAILS || '')
    .split(',')
    .map((s) => s.trim().toLowerCase())
    .filter(Boolean);
}

export function isEmailSignupEnabled() {
  return allowedEmails().length > 0;
}

/** Expects a normalized (trimmed, lower-case) address. */
export function canSignUpByEmail(email) {
  const allowed = allowedEmails();
  return allowed.includes('*') || allowed.includes(email);
}
