import { ApiError } from './error';

export const STANDARD_TIMEOUT_MS = 15_000;
export const AI_TIMEOUT_MS = 65_000;
export const MAX_UPLOAD_BYTES = 5 * 1024 * 1024;
export const DEMO_EMAILS = new Set([
  'enseignant@demo.quizora.test',
  'participant@demo.quizora.test',
]);

class ApiClient {
  private token: string | null = null;
  private unauthorizedHandler: (() => void) | null = null;

  get baseOrigin(): string {
    const configured = import.meta.env.VITE_API_ORIGIN?.trim();
    if (configured) return configured.replace(/\/+$/, '');
    return '';
  }

  setToken(token: string | null): void {
    this.token = token;
  }

  getToken(): string | null {
    return this.token;
  }

  setUnauthorizedHandler(handler: (() => void) | null): void {
    this.unauthorizedHandler = handler;
  }

  resolveApiUrl(path: string): string {
    const normalized = path.startsWith('/') ? path : `/${path}`;
    return `${this.baseOrigin}/api${normalized}`;
  }

  resolveWebSocketUrl(): string {
    const origin = this.baseOrigin || window.location.origin;
    const url = new URL('/ws/live', origin);
    url.protocol = url.protocol === 'https:' ? 'wss:' : 'ws:';
    return url.toString();
  }

  shareLink(code: string): string {
    return `${window.location.origin}/quiz/${encodeURIComponent(code)}`;
  }

  private buildHeaders(hasJsonBody = false): HeadersInit {
    const headers: Record<string, string> = {};
    if (this.token) {
      headers.Authorization = `Bearer ${this.token}`;
    }
    if (hasJsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    return headers;
  }

  private async exchange(
    input: string,
    init: RequestInit,
    longTimeout = false,
  ): Promise<Response> {
    const controller = new AbortController();
    const timeoutMs = longTimeout ? AI_TIMEOUT_MS : STANDARD_TIMEOUT_MS;
    const timer = window.setTimeout(() => controller.abort(), timeoutMs);

    let response: Response;
    try {
      response = await fetch(input, { ...init, signal: controller.signal });
    } catch (error) {
      if (error instanceof DOMException && error.name === 'AbortError') {
        throw new ApiError('Le serveur met trop de temps à répondre.');
      }
      throw new ApiError('Impossible de joindre le serveur Quizora.');
    } finally {
      window.clearTimeout(timer);
    }

    if (response.status >= 400) {
      if (response.status === 401 && this.token) {
        this.unauthorizedHandler?.();
      }
      const text = await response.text().catch(() => '');
      if (text) {
        try {
          const parsed = JSON.parse(text) as Record<string, unknown>;
          if (Array.isArray(parsed.fields) && parsed.fields.length > 0) {
            throw new ApiError(parsed.fields.join('\n'), response.status);
          }
          if (typeof parsed.detail === 'string' && parsed.detail.trim()) {
            throw new ApiError(parsed.detail, response.status);
          }
        } catch (err) {
          if (err instanceof ApiError) throw err;
        }
      }
      const fallback =
        response.status === 401
          ? 'Veuillez vous reconnecter.'
          : response.status === 403
            ? 'Accès refusé.'
            : response.status === 404
              ? 'Ressource introuvable.'
              : `La demande a échoué (${response.status}).`;
      throw new ApiError(fallback, response.status);
    }

    return response;
  }

  async request<T>(
    method: 'GET' | 'POST' | 'PUT' | 'DELETE',
    path: string,
    body?: unknown,
  ): Promise<T> {
    const hasBody = body !== undefined;
    const response = await this.exchange(
      this.resolveApiUrl(path),
      {
        method,
        headers: this.buildHeaders(hasBody),
        body: hasBody ? JSON.stringify(body) : undefined,
      },
      path.startsWith('/assistance/ai/'),
    );
    if (response.status === 204) {
      return undefined as T;
    }
    const text = await response.text();
    if (!text) return undefined as T;
    return JSON.parse(text) as T;
  }

  get<T>(path: string): Promise<T> {
    return this.request<T>('GET', path);
  }

  post<T>(path: string, body?: unknown): Promise<T> {
    return this.request<T>('POST', path, body);
  }

  put<T>(path: string, body: unknown): Promise<T> {
    return this.request<T>('PUT', path, body);
  }

  delete<T = void>(path: string): Promise<T> {
    return this.request<T>('DELETE', path);
  }

  async upload<T>(
    path: string,
    file: File,
    fields: Record<string, string> = {},
  ): Promise<T> {
    if (file.size > MAX_UPLOAD_BYTES) {
      throw new ApiError('Le fichier dépasse la limite autorisée de 5 Mo.');
    }
    const form = new FormData();
    form.append('file', file, file.name);
    for (const [key, value] of Object.entries(fields)) {
      form.append(key, value);
    }
    const response = await this.exchange(
      this.resolveApiUrl(path),
      {
        method: 'POST',
        headers: this.buildHeaders(false),
        body: form,
      },
      path.startsWith('/assistance/ai/'),
    );
    return (await response.json()) as T;
  }

  async download(path: string): Promise<Blob> {
    const response = await this.exchange(
      this.resolveApiUrl(path),
      {
        method: 'GET',
        headers: this.buildHeaders(false),
      },
      false,
    );
    return response.blob();
  }
}

export const apiClient = new ApiClient();
