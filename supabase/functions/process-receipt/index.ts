import { GoogleGenAI, Type } from "npm:@google/genai";
import { corsHeaders } from "../_shared/cors.ts";

type ReceiptItem = {
  name: string;
  price?: number;
  qty?: number;
};

type ReceiptResult = {
  amount: number;
  category: string;
  merchant: string;
  date: string;
  items: ReceiptItem[];
};

const receiptSchema = {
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

function normalizeBase64(input: string): string {
  return input.replace(/^data:image\/[a-zA-Z]+;base64,/, "");
}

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
    const imageBase64 = body?.image_base64;
    if (!imageBase64 || typeof imageBase64 !== "string") {
      return new Response(JSON.stringify({ error: "image_base64 is required" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const ai = new GoogleGenAI({ apiKey });
    const normalized = normalizeBase64(imageBase64);

    const result = await ai.models.generateContent({
      model: "gemini-flash-lite-latest",
      contents: [
        {
          role: "user",
          parts: [
            {
              text:
                "Extract receipt information. Return only valid JSON matching schema. " +
                "Use ISO date (YYYY-MM-DD) when possible; otherwise best guess.",
            },
            {
              inlineData: {
                mimeType: "image/jpeg",
                data: normalized,
              },
            },
          ],
        },
      ],
      config: {
        responseMimeType: "application/json",
        responseSchema: receiptSchema,
        // Keep OCR cheap/fast by requesting lower media understanding detail.
        // Newer Gemini SDKs honor this field where available.
        mediaResolution: "MEDIUM",
      },
    });

    const raw = result.text ?? "{}";
    const parsed = JSON.parse(raw) as ReceiptResult;

    return new Response(
      JSON.stringify({
        data: parsed,
        metadata: { model: "gemini-flash-lite-latest" },
      }),
      {
        status: 200,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  } catch (error) {
    return new Response(
      JSON.stringify({
        error: "Failed to process receipt",
        details: error instanceof Error ? error.message : String(error),
      }),
      {
        status: 500,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      },
    );
  }
});

