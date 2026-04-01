import { randomUUID } from "node:crypto";
import { mkdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";

type ChallengeRecord = {
  expiresAt: number;
};

type AttestationRecord = {
  keyId: string;
  publicKey: string;
  signCount: number;
};

type PersistedState = {
  challenges: Array<[string, ChallengeRecord]>;
  attestations: Array<[string, AttestationRecord]>;
};

export class AppAttestStore {
  private challenges = new Map<string, ChallengeRecord>();
  private attestations = new Map<string, AttestationRecord>();

  constructor(
    private readonly challengeTTLSeconds: number,
    private readonly persistenceFile: string
  ) {
    this.loadPersistedState();
    this.pruneExpiredChallenges();
  }

  issueChallenge(): string {
    this.pruneExpiredChallenges();
    const challenge = randomUUID();
    const nextChallenges = new Map(this.challenges);
    nextChallenges.set(challenge, {
      expiresAt: Date.now() + this.challengeTTLSeconds * 1000
    });
    this.persistState(nextChallenges, this.attestations);
    this.challenges = nextChallenges;
    return challenge;
  }

  consumeChallenge(challenge: string): boolean {
    this.pruneExpiredChallenges();
    const record = this.challenges.get(challenge);
    if (!record) {
      return false;
    }

    const nextChallenges = new Map(this.challenges);
    nextChallenges.delete(challenge);
    this.persistState(nextChallenges, this.attestations);
    this.challenges = nextChallenges;
    return record.expiresAt > Date.now();
  }

  storeAttestation(record: AttestationRecord): void {
    const nextAttestations = new Map(this.attestations);
    nextAttestations.set(record.keyId, record);
    this.persistState(this.challenges, nextAttestations);
    this.attestations = nextAttestations;
  }

  findAttestation(keyId: string): AttestationRecord | undefined {
    return this.attestations.get(keyId);
  }

  updateSignCount(keyId: string, signCount: number): void {
    const record = this.attestations.get(keyId);
    if (!record) {
      return;
    }

    const nextAttestations = new Map(this.attestations);
    nextAttestations.set(keyId, {
      ...record,
      signCount
    });
    this.persistState(this.challenges, nextAttestations);
    this.attestations = nextAttestations;
  }

  private pruneExpiredChallenges(): void {
    const now = Date.now();
    let changed = false;
    for (const [challenge, record] of this.challenges.entries()) {
      if (record.expiresAt <= now) {
        this.challenges.delete(challenge);
        changed = true;
      }
    }

    if (changed) {
      this.persistState(this.challenges, this.attestations);
    }
  }

  private loadPersistedState(): void {
    const candidates = [this.persistenceFile, this.backupFile()];

    for (const candidate of candidates) {
      try {
        const rawState = readFileSync(candidate, "utf8");
        const persistedState = JSON.parse(rawState) as PersistedState;
        for (const [challenge, record] of persistedState.challenges ?? []) {
          this.challenges.set(challenge, record);
        }
        for (const [keyId, record] of persistedState.attestations ?? []) {
          this.attestations.set(keyId, record);
        }
        return;
      } catch {
        continue;
      }
    }

    // Starting fresh is fine if neither persisted file is available.
  }

  private persistState(
    challenges: Map<string, ChallengeRecord>,
    attestations: Map<string, AttestationRecord>
  ): void {
    mkdirSync(dirname(this.persistenceFile), {
      recursive: true
    });

    const serializedState = JSON.stringify(
      {
        challenges: Array.from(challenges.entries()),
        attestations: Array.from(attestations.entries())
      } satisfies PersistedState,
      null,
      2
    );

    this.atomicWrite(this.persistenceFile, serializedState);
    this.atomicWrite(this.backupFile(), serializedState);
  }

  private atomicWrite(targetFile: string, contents: string): void {
    const tempFile = `${targetFile}.tmp`;
    writeFileSync(tempFile, contents, "utf8");
    rmSync(targetFile, {
      force: true
    });
    renameSync(tempFile, targetFile);
  }

  private backupFile(): string {
    return `${this.persistenceFile}.bak`;
  }
}
