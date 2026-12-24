/**
 * Every regular expression of the web. The input rules match the backend's
 * (bcube-security: ValidationPatterns) and are deliberately lenient: they catch typos, not every
 * exotic case. An empty value passes: whether a field is required is Validators.required's job.
 */
export const PATTERNS = {
  /** Something, an @, something. */
  email: /^[^\s@<>]+@[^\s@<>]+$/,
  /** Digits, optionally grouped with spaces, / or - and starting with +. */
  phone: /^\+?[0-9](?:[ \/-]*[0-9]){3,19}$/,
  plz: /^[0-9]{3,10}$/,
  /** At least one letter, no markup or control characters. */
  name: /^(?=.*\p{L})[^<>\p{Cc}]+$/u,
  /** One line of free text. */
  line: /^[^<>\p{Cc}]*$/u,
  /** Letters, digits, - and _ in one word. */
  voucherCode: /^[\p{L}\p{N}_-]{2,40}$/u,
  positiveInteger: /^[1-9]\d*$/,
  digit: /^[0-9]$/,
  sixDigits: /^\d{6}$/,
  isoDate: /^\d{4}-\d{2}-\d{2}$/,
  /** Pages of the customer area a login may return to. */
  userAreaPath: /^\/(studios|studio-details|my-cube|calendar|bookings|booking-details|profile)(?:[/?#]|$)/,
  markdownListItem: /^[-*]\s+/,
  markdownBold: [/\*\*(.+?)\*\*/g, /__(.+?)__/g],
  markdownItalic: [/\*(.+?)\*/g, /_(.+?)_/g],
  lineBreak: /\r?\n/,
  leadingHash: /^#/,
  nameSeparators: /[\s@._-]+/,
  whitespace: /\s+/,
  allWhitespace: /\s+/g,
  nonDigits: /\D/g,
  trailingAuthPath: /\/auth$/,
  queryOrHash: /[?#]/,
  base64Dash: /-/g,
  base64Underscore: /_/g,
  htmlAmpersand: /&/g,
  htmlLessThan: /</g,
  htmlGreaterThan: />/g
} as const;
