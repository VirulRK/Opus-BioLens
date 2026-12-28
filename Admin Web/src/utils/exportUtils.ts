/**
 * Formula-safe CSV & JSON export utilities for BioLens compliance reports.
 */
import type { AuditLogEntry } from '../types/admin';

const CSV_FORMULA_PREFIXES = ['=', '+', '-', '@', '\t', '\r'];

/** Neutralize leading formula characters to prevent spreadsheet formula injection. */
export function sanitizeCsvCell(value: unknown): string {
  const str = value === null || value === undefined ? '' : String(value);
  const safe =
    str.length > 0 && CSV_FORMULA_PREFIXES.includes(str[0]) ? `'${str}` : str;
  return `"${safe.replace(/"/g, '""')}"`;
}

/** Build a CSV document string from filtered audit log entries. */
export function buildAuditCsv(logs: AuditLogEntry[]): string {
  const headers = [
    '_id',
    'created_at',
    'category',
    'event_type',
    'actor_label',
    'target_id',
    'ip_address',
    'summary',
    'reason',
  ];
  const rows = logs.map((entry) =>
    [
      entry._id,
      entry.created_at,
      entry.category,
      entry.event_type,
      entry.actor_label,
      entry.target_id,
      entry.ip_address,
      entry.summary,
      entry.reason ?? '',
    ]
      .map((cell) => sanitizeCsvCell(cell))
      .join(','),
  );
  return [headers.join(','), ...rows].join('\n');
}

/** Trigger a client-side file download cleanly in the browser. */
export function triggerDownload(filename: string, content: string, mime: string): void {
  const blob = new Blob([content], { type: mime });
  const url = URL.createObjectURL(blob);
  const link = document.createElement('a');
  link.href = url;
  link.download = filename;
  link.click();
  URL.revokeObjectURL(url);
}
