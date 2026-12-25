// CRYPTEX AI Analyst — server-side model proxy.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const apiKey = Deno.env.get("OPENAI_API_KEY");
  if (!supabaseUrl || !anonKey || !apiKey) return json({ error: "AI service is not configured" }, 503);

  const auth = req.headers.get("Authorization") || "";
  const supabase = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: auth } } });
  const { data: { user }, error: authError } = await supabase.auth.getUser();
  if (authError || !user) return json({ error: "Authentication required" }, 401);

  let body: { question?: string; market?: unknown };
  try { body = await req.json(); } catch { return json({ error: "Invalid JSON" }, 400); }
  const question = String(body.question || "").trim();
  if (question.length < 3 || question.length > 2000) return json({ error: "Question must be 3–2000 characters" }, 400);

  const { data: quotaAllowed, error: quotaError } = await supabase.rpc("consume_ai_analyst_quota");
  if (quotaError) return json({ error: "AI usage control is unavailable" }, 503);
  if (!quotaAllowed) return json({ error: "Daily AI request limit reached. Try again tomorrow." }, 429);

  const market = JSON.stringify(body.market ?? {}).slice(0, 12000);
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 30000);
  try {
    const response = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      signal: controller.signal,
      headers: { "Authorization": `Bearer ${apiKey}`, "Content-Type": "application/json" },
      body: JSON.stringify({
        model: Deno.env.get("OPENAI_MODEL") || "gpt-4.1-mini",
        temperature: 0.25,
        max_tokens: 900,
        messages: [
          { role: "system", content: "Ты CRYPTEX AI Analyst — аналитический помощник по крипторынку. Отвечай по-русски, структурно и понятно. Отделяй факты из переданного снимка рынка от гипотез. Не выдумывай котировки, индикаторы, новости или источники. Если данных недостаточно, прямо скажи об этом. Давай бычий, базовый и медвежий сценарии только как условные сценарии, указывай условия отмены и риски. Не обещай доходность, не выдавай персональные инвестиционные рекомендации и не представляй ответ как гарантированный сигнал. Данные рынка ниже могут быть неполными и устаревшими." },
          { role: "user", content: `Вопрос: ${question}\n\nСнимок публичных данных Bybit Spot из приложения (JSON):\n${market}` }
        ]
      })
    });
    const data = await response.json();
    if (!response.ok) return json({ error: "AI provider request failed", provider_status: response.status }, 502);
    const answer = data?.choices?.[0]?.message?.content;
    if (typeof answer !== "string" || !answer.trim()) return json({ error: "AI returned an empty response" }, 502);
    return json({ answer: answer.slice(0, 12000), model: data.model || "configured-model" });
  } catch (error) {
    return json({ error: error instanceof Error && error.name === "AbortError" ? "AI request timed out" : "AI service unavailable" }, 502);
  } finally {
    clearTimeout(timeout);
  }
});
