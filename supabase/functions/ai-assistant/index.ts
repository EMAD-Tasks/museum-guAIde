// Supabase Edge Function: proxy sicuro per Groq API
// Segreti richiesti: GROQ_API_KEY (impostato via Secrets su Supabase)
// Variabili fornite automaticamente da Supabase: SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const LANGS: Record<string, string> = {
  it: "italiano",
  en: "English",
  fr: "français",
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

const DEFAULT_GROQ_MODEL = "openai/gpt-oss-120b";

async function pickAvailableGroqModel(groqKey: string): Promise<string | null> {
  const res = await fetch("https://api.groq.com/openai/v1/models", {
    headers: { Authorization: `Bearer ${groqKey}` },
  });
  if (!res.ok) return null;
  const data = await res.json();
  const list = Array.isArray(data?.data) ? data.data : [];
  const excluded = ["whisper", "tts", "orpheus", "guard", "safeguard", "embed"];
  const candidates = list
    .map((m: { id?: string; active?: boolean }) => m)
    .filter(
      (m: { id?: string; active?: boolean }) =>
        typeof m.id === "string" &&
        m.active !== false &&
        !excluded.some((kw) => m.id!.toLowerCase().includes(kw)),
    );
  const preferred =
    candidates.find((m: { id: string }) => m.id.includes("gpt-oss")) ??
    candidates.find((m: { id: string }) => m.id.includes("llama")) ??
    candidates[0];
  return preferred?.id ?? null;
}

async function callGroq(groqKey: string, system: string, user: string): Promise<string> {
  const configuredModel = (Deno.env.get("GROQ_MODEL") ?? "").trim();
  const initialModel = configuredModel || DEFAULT_GROQ_MODEL;

  const requestCompletion = (model: string) =>
    fetch("https://api.groq.com/openai/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${groqKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model,
        temperature: 0.3,
        messages: [
          { role: "system", content: system },
          { role: "user", content: user },
        ],
      }),
    });

  let res = await requestCompletion(initialModel);
  if (res.status === 404 && !configuredModel) {
    const fallbackModel = await pickAvailableGroqModel(groqKey);
    if (fallbackModel && fallbackModel !== initialModel) {
      res = await requestCompletion(fallbackModel);
    }
  }

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Groq API error (${res.status}): ${errText}`);
  }

  const data = await res.json();
  return data?.choices?.[0]?.message?.content?.trim() ?? "";
}

async function checkCurator(
  supabaseUrl: string,
  supabaseAnonKey: string,
  admin: ReturnType<typeof createClient>,
  authHeader: string,
): Promise<boolean> {
  if (!authHeader.startsWith("Bearer ")) return false;
  const token = authHeader.slice("Bearer ".length).trim();
  if (!token || token.startsWith("sb_publishable_")) return false;
  try {
    const userClient = createClient(supabaseUrl, supabaseAnonKey);
    const { data: userData, error } = await userClient.auth.getUser(token);
    if (error || !userData?.user) return false;
    const { data: curatorRow } = await admin
      .from("curators")
      .select("user_id")
      .eq("user_id", userData.user.id)
      .maybeSingle();
    return curatorRow !== null;
  } catch (e) {
    console.error("checkCurator failed:", e);
    return false;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
    const groqKey = (Deno.env.get("GROQ_API_KEY") ?? "").trim();

    if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
      return jsonResponse(
        { error: "Missing Supabase environment configuration" },
        500,
      );
    }

    const admin = createClient(supabaseUrl, serviceRoleKey);
    const authHeader = req.headers.get("Authorization") ?? "";

    let payload: {
      mode?: string;
      artworkId?: string;
      question?: string;
      lang?: string;
    };
    try {
      payload = await req.json();
    } catch {
      return jsonResponse({ error: "Invalid JSON body" }, 400);
    }

    const { mode, artworkId } = payload;
    if (!artworkId || (mode !== "generate" && mode !== "ask")) {
      return jsonResponse({ error: "Invalid mode or artworkId" }, 400);
    }

    const { data: artwork, error: artError } = await admin
      .from("artworks")
      .select("id, title, artist, year, catalog, approved")
      .eq("id", artworkId)
      .maybeSingle();

    if (artError) {
      return jsonResponse({ error: `DB error: ${artError.message}` }, 500);
    }
    if (!artwork) {
      return jsonResponse({ error: "Artwork not found" }, 404);
    }

    if (mode === "generate") {
      const isCurator = await checkCurator(
        supabaseUrl,
        supabaseAnonKey,
        admin,
        authHeader,
      );
      if (!isCurator) {
        return jsonResponse({ error: "Curator authentication required" }, 403);
      }

      const cards: Record<string, string> = {};
      for (const [code, langName] of Object.entries(LANGS)) {
        let generated = "";
        if (groqKey) {
          generated = await callGroq(
            groqKey,
            `Scrivi la scheda di un'opera per i visitatori di un museo: 2-3 frasi, tono coinvolgente, usa solo i dati del catalogo. Rispondi in ${langName}.`,
            `${artwork.title}, ${artwork.artist}, ${artwork.year}.\n${artwork.catalog}`,
          );
        }
        const content =
          generated ||
          `${artwork.title} - ${artwork.artist}, ${artwork.year}. ${artwork.catalog}`;
        cards[code] = content;

        const { error: upsertErr } = await admin
          .from("cards")
          .upsert(
            { artwork_id: artwork.id, lang: code, content },
            { onConflict: "artwork_id,lang" },
          );
        if (upsertErr) {
          return jsonResponse({ error: upsertErr.message }, 500);
        }
      }

      await admin
        .from("artworks")
        .update({ approved: false })
        .eq("id", artwork.id);

      return jsonResponse({ cards });
    }

    // mode === "ask"
    if (!artwork.approved) {
      const isCurator = await checkCurator(
        supabaseUrl,
        supabaseAnonKey,
        admin,
        authHeader,
      );
      if (!isCurator) {
        return jsonResponse({ error: "Artwork is not published" }, 403);
      }
    }

    const question = (payload.question ?? "").trim();
    if (!question) {
      return jsonResponse({ error: "Question is required" }, 400);
    }

    const lang = payload.lang && LANGS[payload.lang] ? payload.lang : "it";
    let answer = "";
    if (groqKey) {
      answer = await callGroq(
        groqKey,
        `Sei l'assistente di un museo. Rispondi solo con le informazioni del catalogo; se mancano, dillo con onesta. Massimo 4 frasi. Rispondi in ${LANGS[lang]}.`,
        `Catalogo: ${artwork.title}, ${artwork.artist}, ${artwork.year}. ${artwork.catalog}\n\nDomanda: ${question}`,
      );
    } else {
      answer = `Modalita demo (GROQ_API_KEY non configurata nella Edge Function). Dal catalogo: ${artwork.catalog}`;
    }

    const { error: insertErr } = await admin.from("questions").insert({
      artwork_id: artwork.id,
      artwork_title: artwork.title,
      question_text: question,
      answer_text: answer,
      lang,
    });
    if (insertErr) {
      console.error("Failed to insert question:", insertErr.message);
    }

    return jsonResponse({ answer });
  } catch (err) {
    console.error("Unhandled Edge Function error:", err);
    const message = err instanceof Error ? err.message : String(err);
    return jsonResponse({ error: message }, 500);
  }
});
