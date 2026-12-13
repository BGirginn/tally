// Tally /v1 HTTP Edge Adapter for Supabase Edge Functions (Deno).
// Enforces 256 KiB raw payload limit, private no-store cache headers on all responses,
// fixed-window rate limiting, and OpenAPI error envelopes forwarding to tally_api.* RPCs.

const MAX_BODY_BYTES = 262_144;
const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX_REQUESTS = 120;

const BASE_HEADERS: Record<string, string> = {
  "Cache-Control": "private, no-store",
  "Content-Type": "application/json; charset=utf-8",
};

interface RateBucket {
  resetAt: number;
  count: number;
}

const rateBuckets = new Map<string, RateBucket>();

function errorResponse(
  status: number,
  code: string,
  messageKey: string,
  requestId: string,
  retryable: boolean,
  extraHeaders: Record<string, string> = {},
): Response {
  return new Response(
    JSON.stringify({
      error: {
        code,
        message_key: messageKey,
        request_id: requestId,
        retryable,
      },
    }),
    {
      status,
      headers: {
        ...BASE_HEADERS,
        "X-Request-Id": requestId,
        ...extraHeaders,
      },
    },
  );
}

function checkRateLimit(key: string, nowMs: number): number | null {
  if (rateBuckets.size >= 10000) {
    for (const [id, bucket] of rateBuckets) {
      if (bucket.resetAt <= nowMs) rateBuckets.delete(id);
    }
    if (rateBuckets.size >= 10000 && !rateBuckets.has(key)) return 60;
  }
  const existing = rateBuckets.get(key);
  if (!existing || existing.resetAt <= nowMs) {
    rateBuckets.set(key, { resetAt: nowMs + RATE_LIMIT_WINDOW_MS, count: 1 });
    return null;
  }
  if (existing.count >= RATE_LIMIT_MAX_REQUESTS) {
    return Math.max(1, Math.ceil((existing.resetAt - nowMs) / 1000));
  }
  existing.count += 1;
  return null;
}

interface Runtime {
  supabaseUrl: string;
  publishableKey: string;
  send: (url: string, options: RequestInit) => Promise<Response>;
}

export async function handle(
  req: Request,
  runtime: Runtime,
): Promise<Response> {
  const requestId = req.headers.get("x-request-id") ?? crypto.randomUUID();
  const url = new URL(req.url);
  const path = url.pathname.replace(/^\/tally-v1/, "");

  const { supabaseUrl, publishableKey } = runtime;
  if (!supabaseUrl || !publishableKey) {
    return errorResponse(
      503,
      "service_unavailable",
      "error.service_unavailable",
      requestId,
      true,
    );
  }

  const rawBody = req.method === "GET" || req.method === "HEAD"
    ? new Uint8Array(0)
    : new Uint8Array(await req.arrayBuffer());
  if (rawBody.byteLength > MAX_BODY_BYTES) {
    return errorResponse(
      413,
      "payload_too_large",
      "error.payload_too_large",
      requestId,
      false,
    );
  }

  const authHeader = req.headers.get("authorization") ?? "";
  if (path !== "/v1/config" && !authHeader.startsWith("Bearer ")) {
    return errorResponse(
      401,
      "unauthorized",
      "error.unauthorized",
      requestId,
      false,
    );
  }

  const subject = authHeader || (req.headers.get("x-forwarded-for") ?? "anon");
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(subject),
  );
  const rateKey = Array.from(new Uint8Array(digest)).join(".");
  const retryAfter = checkRateLimit(rateKey, Date.now());
  if (retryAfter !== null) {
    return errorResponse(
      429,
      "rate_limited",
      "error.rate_limited",
      requestId,
      true,
      {
        "Retry-After": String(retryAfter),
      },
    );
  }

  let parsedBody: Record<string, unknown> = {};
  if (rawBody.byteLength > 0) {
    try {
      const input = JSON.parse(new TextDecoder().decode(rawBody));
      if (!input || typeof input !== "object" || Array.isArray(input)) {
        return errorResponse(
          422,
          "validation_failed",
          "error.invalid_json",
          requestId,
          false,
        );
      }
      parsedBody = input;
    } catch {
      return errorResponse(
        422,
        "validation_failed",
        "error.invalid_json",
        requestId,
        false,
      );
    }
  }

  let rpcName: string | null = null;
  let rpcPayload: Record<string, unknown> = parsedBody;

  if (req.method === "GET" && path === "/v1/config") {
    rpcName = "app_config_get_v1";
    rpcPayload = {
      p_platform: url.searchParams.get("platform") ?? "ios",
      p_channel: url.searchParams.get("channel") ?? "prod",
    };
  } else if (req.method === "PATCH" && path === "/v1/me") {
    rpcName = "profile_upsert_v1";
  } else if (req.method === "POST" && path === "/v1/sync/push") {
    rpcName = "sync_push_entries_v1";
  } else if (req.method === "GET" && path === "/v1/sync/pull") {
    rpcName = "sync_pull_v1";
    rpcPayload = {
      device_id: url.searchParams.get("device_id"),
      cursor_value: url.searchParams.get("cursor"),
      page_size: Number(url.searchParams.get("limit") ?? "100"),
    };
  } else if (req.method === "POST" && path === "/v1/sync/snapshots") {
    rpcName = "sync_begin_snapshot_v1";
  } else if (req.method === "POST" && path === "/v1/groups") {
    rpcName = "group_create_v1";
  } else if (req.method === "GET" && path === "/v1/groups") {
    rpcName = "group_list_v1";
    rpcPayload = {};
  } else if (req.method === "POST" && path === "/v1/account/delete") {
    rpcName = "account_request_deletion_v1";
  }

  if (!rpcName) {
    return errorResponse(
      404,
      "not_found",
      "error.route_not_found",
      requestId,
      false,
    );
  }

  let upstream: Response;
  let upstreamText: string;
  try {
    upstream = await runtime.send(`${supabaseUrl}/rest/v1/rpc/${rpcName}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "Content-Profile": "tally_api",
        "apikey": publishableKey,
        ...(authHeader ? { Authorization: authHeader } : {}),
      },
      signal: AbortSignal.timeout(10000),
      body: JSON.stringify(rpcPayload),
    });

    upstreamText = await upstream.text();
  } catch {
    return errorResponse(
      503,
      "service_unavailable",
      "error.service_unavailable",
      requestId,
      true,
    );
  }
  if (!upstream.ok) {
    const status = upstream.status >= 500
      ? 503
      : [401, 403, 404, 409, 429].includes(upstream.status)
      ? upstream.status
      : 422;
    if (status === 429) {
      return errorResponse(
        429,
        "rate_limited",
        "error.rate_limited",
        requestId,
        true,
        {
          "Retry-After": upstream.headers.get("Retry-After") ?? "60",
        },
      );
    }
    return errorResponse(
      status,
      "rpc_failed",
      `error.http_${status}`,
      requestId,
      status >= 500,
    );
  }

  return new Response(upstreamText, {
    status: 200,
    headers: {
      ...BASE_HEADERS,
      "X-Request-Id": requestId,
    },
  });
}
