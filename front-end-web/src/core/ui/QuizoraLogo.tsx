export function QuizoraLogo({
  size = 36,
  showWordmark = false,
  light = false,
}: {
  size?: number;
  showWordmark?: boolean;
  light?: boolean;
}) {
  return (
    <span className="inline-flex items-center gap-2.5 select-none">
      <svg
        width={size}
        height={size}
        viewBox="0 0 64 64"
        fill="none"
        aria-hidden="true"
        className="shrink-0"
      >
        <rect
          width="64"
          height="64"
          rx="16"
          fill={light ? '#FFFFFF' : '#0F1D36'}
        />
        <circle
          cx="31"
          cy="30"
          r="16"
          stroke={light ? '#0F1D36' : '#FFFFFF'}
          strokeWidth="6.5"
        />
        <path
          d="M38.5 37.5L49 48"
          stroke="#0D9488"
          strokeWidth="6.5"
          strokeLinecap="round"
        />
        <circle cx="47" cy="17" r="4" fill="#5EEAD4" />
      </svg>
      {showWordmark && (
        <span
          className={`text-lg font-extrabold tracking-tight ${
            light ? 'text-white' : 'text-navy'
          }`}
        >
          Quizora
        </span>
      )}
    </span>
  );
}
