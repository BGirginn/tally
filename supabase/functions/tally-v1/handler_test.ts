import { handle } from "./handler.ts";

function request(id: string, body?: string) {
  return new Request("https://example.invalid/tally-v1/v1/groups", {
    method: body ? "POST" : "GET",
    headers: id ? { authorization: "Bearer " + id } : {},
    body,
  });
}

const runtime = {
  supabaseUrl: "https://example.invalid",
  publishableKey: "synthetic",
  send: async () => new Response("[]"),
};

function check(response: Response, status: number) {
  if (
    response.status !== status || !response.headers.get("X-Request-Id") ||
    response.headers.get("Cache-Control") !== "private, no-store"
  ) {
    throw Error("Unexpected HTTP envelope");
  }
}

Deno.test("authorization, invalid input and size errors stop before RPC", async () => {
  const offline = {
    ...runtime,
    send: async () => {
      throw Error("unexpected");
    },
  };
  check(await handle(request(""), offline), 401);
  check(await handle(request("invalid", "null"), offline), 422);
  check(await handle(request("long", "x".repeat(262145)), offline), 413);
});

Deno.test("group list uses tally_api and a private response", async () => {
  const response = await handle(request("group"), {
    ...runtime,
    send: async (url, options) => {
      if (
        !url.endsWith("/rpc/group_list_v1") ||
        new Headers(options.headers).get("Content-Profile") !== "tally_api"
      ) {
        throw Error("Unexpected adapter");
      }
      return new Response("[]");
    },
  });
  check(response, 200);
});

Deno.test("request 121 is deferred without affecting a second caller", async () => {
  for (let i = 0; i < 120; i++) {
    check(await handle(request("batch"), runtime), 200);
  }
  const limited = await handle(request("batch"), runtime);
  check(limited, 429);
  if (Number(limited.headers.get("Retry-After")) <= 0) {
    throw Error("Missing delay");
  }
  check(await handle(request("second"), runtime), 200);
});

Deno.test("upstream conflicts and transient failures remain distinct", async () => {
  for (const [input, expected] of [[409, 409], [429, 429], [500, 503]]) {
    const result = await handle(request("retry"), {
      ...runtime,
      send: async () => new Response("private", { status: input }),
    });
    check(result, expected);
    if ((await result.text()).includes("private")) {
      throw Error("Unexpected content");
    }
  }
});
