import { GoogleGenAI, Type } from "npm:@google/genai";
import { corsHeaders } from "../_shared/cors.ts";

const entrySchema = {
  type: Type.OBJECT,
  properties: {
    amount: { type: Type.NUMBER },
    category: { type: Type.STRING },
    merchant: { type: Type.STRING },
    date: { type: Type.STRING },
    items: {
      type: Type.ARRAY,
      items: {
        type: Type.OBJECT,
        properties: {
          name: { type: Type.STRING },
          price: { type: Type.NUMBER },
          qty: { type: Type.NUMBER },
        },
        required: ["name"],
      },
    },
  },
  required: ["amount", "category", "merchant", "date", "items"],
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  try {
    const apiKey = Deno.env.get("GEMINI_API_KEY");
    if (!apiKey) throw new Error("Missing GEMINI_API_KEY");

    const body = await req.json();
    const text = body?.text;
    const currency = body?.currency ?? "USD";
    const now = body?.now ?? new Date().toISOString();
    if (!text || typeof text !== "string") {
      return new Response(JSON.stringify({ error: "text is required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const ai = new GoogleGenAI({ apiKey });
    const result = await ai.models.generateContent({
      model: "gemini-flash-lite-latest",
      contents: [
        {
          role: "user",
          parts: [
            {
              text:
                `Parse this wallet entry into structured JSON. Currency=${currency}, now=${now}. ` +
                "Infer merchant/category when possible. Return only JSON matching schema.",
            },
            { text },
          ],
        },
      ],
      config: {
        responseMimeType: "application/json",
        responseSchema: entrySchema,
      },
    });

    const parsed = JSON.parse(result.text ?? "{}");
    return new Response(JSON.stringify({ data: parsed }), {
      status: 200,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: "Failed to parse entry",
        details: error instanceof Error ? error.message : String(error),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});

