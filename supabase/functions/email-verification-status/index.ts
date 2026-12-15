const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (request.method !== "POST") {
    return jsonResponse({ verified: false }, 405);
  }

  let input: Record<string, unknown>;
  try {
    input = await request.json();
  } catch {
    return jsonResponse({ verified: false }, 400);
  }

  const userId = typeof input.user_id === "string" ? input.user_id : "";
  const email = typeof input.email === "string" ? input.email.trim().toLowerCase() : "";
  const proof = typeof input.proof === "string" ? input.proof : "";
  if (
    !/^[0-9a-f-]{36}$/i.test(userId) ||
    !/^[^\s@]+@upi\.edu$/.test(email) ||
    !/^[0-9a-f]{64}$/.test(proof)
  ) {
    return jsonResponse({ verified: false }, 400);
  }

  const projectUrl = Deno.env.get("SUPABASE_URL");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!projectUrl || !serviceRoleKey) {
    return jsonResponse({ verified: false }, 503);
  }

  try {
    const response = await fetch(
      `${projectUrl}/auth/v1/admin/users/${encodeURIComponent(userId)}`,
      {
        headers: {
          apikey: serviceRoleKey,
          Authorization: `Bearer ${serviceRoleKey}`,
        },
      },
    );
    if (!response.ok) {
      return jsonResponse({ verified: false }, 503);
    }

    const user = await response.json();
    const metadata = user.user_metadata ?? {};
    const verified =
      user.email?.toLowerCase() === email &&
      metadata.verification_proof === proof &&
      user.email_confirmed_at != null;
    return jsonResponse({ verified });
  } catch {
    return jsonResponse({ verified: false }, 503);
  }
});