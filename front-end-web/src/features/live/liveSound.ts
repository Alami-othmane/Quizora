export type LiveSoundEffect =
  | 'playerJoin'
  | 'questionStart'
  | 'choiceTap'
  | 'answerSubmit'
  | 'countdownTick'
  | 'revealCorrect'
  | 'revealWrong'
  | 'podiumFanfare';

const SOUND_PATHS: Record<LiveSoundEffect, string> = {
  playerJoin: '/sounds/player_join.wav',
  questionStart: '/sounds/question_start.wav',
  choiceTap: '/sounds/choice_tap.wav',
  answerSubmit: '/sounds/answer_submit.wav',
  countdownTick: '/sounds/countdown_tick.wav',
  revealCorrect: '/sounds/reveal_correct.wav',
  revealWrong: '/sounds/reveal_wrong.wav',
  podiumFanfare: '/sounds/podium_fanfare.wav',
};

const MUTE_KEY = 'quizora_live_sound_muted';

export class LiveSoundService {
  private muted: boolean;
  private readonly silent: boolean;
  private readonly onPlay?: (effect: LiveSoundEffect) => void;
  private activeAudio: HTMLAudioElement | null = null;

  constructor(options?: {
    silent?: boolean;
    initialMuted?: boolean;
    onPlay?: (effect: LiveSoundEffect) => void;
  }) {
    this.silent = options?.silent ?? false;
    this.onPlay = options?.onPlay;
    this.muted = options?.initialMuted ?? this.readStoredMute();
  }

  private readStoredMute(): boolean {
    if (this.silent) return false;
    try {
      return window.localStorage.getItem(MUTE_KEY) === 'true';
    } catch {
      return false;
    }
  }

  isMuted(): boolean {
    return this.muted;
  }

  setMuted(next: boolean): void {
    this.muted = next;
    if (next && this.activeAudio) {
      try {
        this.activeAudio.pause();
      } catch {
        // Ignore pause errors.
      }
    }
    if (!this.silent) {
      try {
        window.localStorage.setItem(MUTE_KEY, String(next));
      } catch {
        // Ignore storage errors.
      }
    }
  }

  play(effect: LiveSoundEffect): void {
    if (this.muted) return;
    if (this.silent) {
      this.onPlay?.(effect);
      return;
    }
    try {
      if (this.activeAudio) {
        this.activeAudio.pause();
        this.activeAudio.currentTime = 0;
      }
      const audio = new Audio(SOUND_PATHS[effect]);
      this.activeAudio = audio;
      const promise = audio.play();
      if (promise && typeof promise.catch === 'function') {
        promise.catch(() => {
          // Browser autoplay policy may block audio before first interaction.
        });
      }
    } catch {
      // Ignore environments without HTMLAudioElement support.
    }
  }

  dispose(): void {
    if (this.activeAudio) {
      try {
        this.activeAudio.pause();
      } catch {
        // Ignore.
      }
      this.activeAudio = null;
    }
  }
}
