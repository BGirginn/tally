import { runJob, type Services } from "./workers.ts";

const job = {
  id: "00000000-0000-4000-8000-000000000001",
  owner: "00000000-0000-4000-8000-000000000002",
};

function fixture() {
  const calls: unknown[] = [];
  const services: Services = {
    async send(_, __, message) {
      calls.push(message);
    },
    async purgeIfPending(id) {
      calls.push(id);
    },
    async writeExport(_, __, path) {
      calls.push(path);
    },
    async sign(path, seconds) {
      calls.push([path, seconds]);
      return "https://example.invalid/download";
    },
  };
  return { services, calls };
}

function equal(actual: unknown, expected: unknown) {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    throw Error("Mismatch");
  }
}

Deno.test("push requires permission, eligible scope and non-quiet hours", async () => {
  const { services, calls } = fixture();
  const push = {
    ...job,
    kind: "push",
    optedIn: true,
    eligible: true,
    quiet: false,
  } as const;
  equal(await runJob({ ...push, optedIn: false }, services, 0), "rejected");
  equal(await runJob({ ...push, eligible: false }, services, 0), "rejected");
  equal(await runJob({ ...push, quiet: true }, services, 0), "deferred");
  equal(await runJob(push, services, 0), "sent");
  equal(calls, [{ type: "inbox" }]);
});

Deno.test("deletion requires pending ledger, due date and clear hold", async () => {
  const { services, calls } = fixture();
  const deletion = {
    ...job,
    kind: "deletion",
    pending: true,
    legalHold: false,
    dueAt: 10,
  } as const;
  equal(
    await runJob({ ...deletion, legalHold: true }, services, 11),
    "rejected",
  );
  equal(
    await runJob({ ...deletion, pending: false }, services, 11),
    "rejected",
  );
  equal(await runJob(deletion, services, 9), "deferred");
  equal(await runJob(deletion, services, 10), "purged");
  equal(calls, [job.id]);
});

Deno.test("export signs the private owner path after generation", async () => {
  const { services, calls } = fixture();
  const task = {
    ...job,
    kind: "export",
    requester: job.owner,
    active: true,
  } as const;
  equal(await runJob({ ...task, requester: job.id }, services, 0), "rejected");
  equal(await runJob({ ...task, active: false }, services, 0), "rejected");
  equal(await runJob({ ...task, id: "../" }, services, 0), "rejected");
  equal(await runJob(task, services, 0), {
    url: "https://example.invalid/download",
  });
  const path = job.owner + "/" + job.id + ".json";
  equal(calls, [path, [path, 60]]);
});
