// The queue adapter claims jobs atomically and resolves ownership from the
// ledger. Adapters must deduplicate effects by job ID across lease retries.
type Job = { id: string; owner: string };
type Push = Job & {
  kind: "push";
  optedIn: boolean;
  quiet: boolean;
  eligible: boolean;
};
type Deletion = Job & {
  kind: "deletion";
  pending: boolean;
  legalHold: boolean;
  dueAt: number;
};
type Export = Job & {
  kind: "export";
  active: boolean;
  requester: string;
};
export type Work = Push | Deletion | Export;
export interface Services {
  // Recheck consent, scope, and active tokens immediately before delivery.
  send(id: string, owner: string, message: { type: "inbox" }): Promise<void>;
  // Recheck ledger version and holds, purge private objects and account data,
  // then mark completed_at. Preserve the deletion ledger.
  purgeIfPending(id: string, owner: string): Promise<void>;
  // Build the owner's allowed projection in the private exports bucket.
  writeExport(id: string, owner: string, path: string): Promise<void>;
  sign(path: string, seconds: number): Promise<string>;
}

const uuid = /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i;

export async function runJob(job: Work, services: Services, now: number) {
  if (!uuid.test(job.id) || !uuid.test(job.owner)) return "rejected";
  switch (job.kind) {
    case "push":
      if (job.optedIn !== true || job.eligible !== true) return "rejected";
      if (job.quiet !== false) return "deferred";
      await services.send(job.id, job.owner, { type: "inbox" });
      return "sent";
    case "deletion":
      if (job.pending !== true || job.legalHold !== false) return "rejected";
      if (!Number.isFinite(job.dueAt) || !(job.dueAt <= now)) return "deferred";
      await services.purgeIfPending(job.id, job.owner);
      return "purged";
    case "export": {
      if (job.active !== true || job.owner !== job.requester) return "rejected";
      const path = job.owner + "/" + job.id + ".json";
      await services.writeExport(job.id, job.owner, path);
      return { url: await services.sign(path, 60) };
    }
    default:
      return "rejected";
  }
}
