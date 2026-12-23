export const MAX_MIX_DURATION_SECONDS = 35 * 60;

export const MIN_MIX_TRACK_COUNT = 2;

/**
 * When true, server + UI skip max mix duration checks. Temporary ops toggle.
 * SERVER ONLY: read at runtime (MIX_DISABLE_DURATION_LIMIT, not NEXT_PUBLIC_*), so one image serves every
 * environment. Client components receive the value as a prop from their server page.
 */
export function isMixDurationLimitDisabled(): boolean {
  const v = process.env.MIX_DISABLE_DURATION_LIMIT?.trim().toLowerCase();
  return v === '1' || v === 'true' || v === 'yes';
}

export function getEffectiveMaxMixDurationSeconds(
  durationLimitDisabled: boolean = isMixDurationLimitDisabled(),
): number {
  return durationLimitDisabled ? Number.MAX_SAFE_INTEGER : MAX_MIX_DURATION_SECONDS;
}
