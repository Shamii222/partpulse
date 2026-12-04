// POST /functions/v1/verify-play-purchase
// Body: { productId: string, purchaseToken: string, role: "customer" | "vendor" }
// Auth: the user's Supabase JWT (sent automatically by supabase_flutter).
//
// Flow: app buys a consumable in Google Play -> sends the receipt here ->
// we ask Google if it is real & paid -> credit tokens once (idempotent).
// The money itself is paid out by Google to the app owner's Play merchant account.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { googleAccessToken } from "../_shared/google_auth.ts";

const PACKAGE_NAME = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "com.partpulse.app";
const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const jwt = (req.headers.get("Authorization") ?? "").replace("Bearer ", "");
    const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const { data: { user }, error: authErr } = await admin.auth.getUser(jwt);
    if (authErr || !user) return json(401, { error: "NOT_AUTHENTICATED" });

    const body = await req.json();
    const { productId, purchaseToken } = body;
    let role: string = body.role;
    if (!productId || !purchaseToken || !["customer", "vendor"].includes(role)) {
      return json(400, { error: "INVALID_INPUT" });
    }

    const token = await googleAccessToken("https://www.googleapis.com/auth/androidpublisher");
    const url = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${PACKAGE_NAME}` +
      `/purchases/products/${encodeURIComponent(productId)}/tokens/${encodeURIComponent(purchaseToken)}`;
    const g = await fetch(url, { headers: { Authorization: `Bearer ${token}` } });
    if (!g.ok) return json(402, { error: "PURCHASE_NOT_FOUND", detail: await g.text() });
    const receipt = await g.json();

    // purchaseState: 0 = purchased, 1 = cancelled, 2 = pending
    if (receipt.purchaseState !== 0) return json(402, { error: "PURCHASE_NOT_COMPLETED", state: receipt.purchaseState });

    // The app sets obfuscatedAccountId = "<userId>:<role>" when it starts the purchase,
    // so a receipt can only be redeemed by the account that paid, into the right wallet.
    const tag: string | undefined = receipt.obfuscatedExternalAccountId;
    if (tag) {
      const [taggedUser, taggedRole] = tag.split(":");
      if (taggedUser !== user.id) return json(403, { error: "PURCHASE_BELONGS_TO_ANOTHER_ACCOUNT" });
      if (taggedRole === "customer" || taggedRole === "vendor") role = taggedRole;
    }

    const { data: balance, error } = await admin.rpc("credit_play_purchase", {
      p_user: user.id,
      p_role: role,
      p_product: productId,
      p_purchase_token: purchaseToken,
      p_order_id: receipt.orderId ?? null,
      p_price_micros: null,
      p_currency: receipt.regionCode ?? null,
      p_raw: receipt,
    });
    if (error) return json(400, { error: error.message });
    return json(200, { balance });
  } catch (e) {
    return json(500, { error: String(e) });
  }
});
