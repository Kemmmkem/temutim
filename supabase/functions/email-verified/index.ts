// Supabase rewrites HTML GET responses to text/plain on the default *.supabase.co
// domain. Keep this endpoint as a redirect for existing verification emails.
const verificationPage = "https://temutim-5b2f5.web.app";

Deno.serve(() => Response.redirect(verificationPage, 302));