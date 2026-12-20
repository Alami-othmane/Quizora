import { apiClient } from '../../core/api/client';
import type { LiveRoom, RoomConnectionStatus } from '../../core/types/models';

export interface LiveSocketCallbacks {
  onRoomUpdate: (room: LiveRoom, firstSnapshot: boolean) => void;
  onStatusChanged: (status: RoomConnectionStatus) => void;
}

export class LiveSocketClient {
  private socket: WebSocket | null = null;
  private watchdogTimer: number | null = null;
  private reconnectTimer: number | null = null;
  private reconnectAttempt = 0;
  private stopped = false;
  private roomId: string | null = null;
  private callbacks: LiveSocketCallbacks | null = null;
  private synchronized = false;

  connect(roomId: string, callbacks: LiveSocketCallbacks): void {
    this.stopped = false;
    this.roomId = roomId;
    this.callbacks = callbacks;
    this.reconnectAttempt = 0;
    this.openSocket();
  }

  reconnectNow(): void {
    if (this.stopped || !this.roomId || !this.callbacks) return;
    this.clearTimers();
    this.closeSocket();
    this.reconnectAttempt = 0;
    this.openSocket();
  }

  dispose(): void {
    this.stopped = true;
    this.clearTimers();
    this.closeSocket();
  }

  private clearTimers(): void {
    if (this.watchdogTimer !== null) {
      window.clearTimeout(this.watchdogTimer);
      this.watchdogTimer = null;
    }
    if (this.reconnectTimer !== null) {
      window.clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
  }

  private closeSocket(): void {
    if (this.socket) {
      this.socket.onopen = null;
      this.socket.onmessage = null;
      this.socket.onclose = null;
      this.socket.onerror = null;
      try {
        this.socket.close();
      } catch {
        // Ignore close errors.
      }
      this.socket = null;
    }
  }

  private armWatchdog(ms: number): void {
    if (this.watchdogTimer !== null) {
      window.clearTimeout(this.watchdogTimer);
    }
    this.watchdogTimer = window.setTimeout(() => {
      if (this.stopped) return;
      this.closeSocket();
      this.scheduleReconnect();
    }, ms);
  }

  private openSocket(): void {
    if (this.stopped || !this.roomId || !this.callbacks) return;
    const token = apiClient.getToken();
    if (!token) {
      this.callbacks.onStatusChanged('denied');
      return;
    }

    this.synchronized = false;
    this.callbacks.onStatusChanged(
      this.reconnectAttempt === 0 ? 'connecting' : 'reconnecting',
    );
    this.armWatchdog(15_000);

    let ws: WebSocket;
    try {
      ws = new WebSocket(apiClient.resolveWebSocketUrl());
    } catch {
      this.scheduleReconnect();
      return;
    }
    this.socket = ws;

    ws.onopen = () => {
      if (this.stopped || this.socket !== ws) return;
      ws.send(JSON.stringify({ roomId: this.roomId, token }));
    };

    ws.onmessage = (event: MessageEvent<string>) => {
      if (this.stopped || this.socket !== ws) return;
      try {
        const parsed = JSON.parse(event.data) as {
          type?: string;
          room?: LiveRoom;
        };
        if (parsed.type === 'heartbeat') {
          this.armWatchdog(45_000);
          return;
        }
        if (parsed.type === 'room' && parsed.room?.id === this.roomId) {
          this.armWatchdog(45_000);
          const first = !this.synchronized;
          this.synchronized = true;
          this.reconnectAttempt = 0;
          this.callbacks?.onStatusChanged('synchronized');
          this.callbacks?.onRoomUpdate(parsed.room, first);
        }
      } catch {
        // Ignore malformed payloads.
      }
    };

    ws.onerror = () => {
      // Close event will trigger reconnect.
    };

    ws.onclose = (event) => {
      if (this.stopped || this.socket !== ws) return;
      this.clearTimers();
      this.socket = null;
      if (event.code === 1008) {
        this.callbacks?.onStatusChanged('denied');
        return;
      }
      this.scheduleReconnect();
    };
  }

  private scheduleReconnect(): void {
    if (this.stopped) return;
    this.synchronized = false;
    this.callbacks?.onStatusChanged('reconnecting');
    const delayMs = Math.min(20_000, 1500 * 2 ** Math.min(this.reconnectAttempt, 4));
    this.reconnectAttempt += 1;
    this.reconnectTimer = window.setTimeout(() => {
      if (!this.stopped) this.openSocket();
    }, delayMs);
  }
}
