import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { useQueryClient } from '@tanstack/react-query';
/* eslint-disable react-refresh/only-export-components */
import { apiClient, DEMO_EMAILS } from '../api/client';
import type {
  AuthSession,
  LoginRequest,
  RegisterRequest,
  UserProfile,
} from '../types/models';

const TOKEN_KEY = 'quizora_auth_token';
const PROFILE_KEY = 'quizora_auth_profile';

interface AuthContextValue {
  profile: UserProfile | null;
  token: string | null;
  isRestoring: boolean;
  isAuthenticated: boolean;
  canAuthor: boolean;
  isTeacher: boolean;
  isDemoAccount: boolean;
  login: (input: LoginRequest) => Promise<UserProfile>;
  register: (input: RegisterRequest) => Promise<UserProfile>;
  logout: () => void;
  updateProfileName: (name: string) => Promise<UserProfile>;
  refreshProfile: () => Promise<UserProfile | null>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

function readStoredToken(): string | null {
  try {
    return window.localStorage.getItem(TOKEN_KEY);
  } catch {
    return null;
  }
}

function readStoredProfile(): UserProfile | null {
  try {
    const raw = window.localStorage.getItem(PROFILE_KEY);
    if (!raw) return null;
    return JSON.parse(raw) as UserProfile;
  } catch {
    return null;
  }
}

function writeSession(session: AuthSession): void {
  try {
    window.localStorage.setItem(TOKEN_KEY, session.token);
    window.localStorage.setItem(PROFILE_KEY, JSON.stringify(session.profile));
  } catch {
    // Ignore storage quota errors in private browsing.
  }
}

function writeProfile(profile: UserProfile): void {
  try {
    window.localStorage.setItem(PROFILE_KEY, JSON.stringify(profile));
  } catch {
    // Ignore storage quota errors.
  }
}

function clearStorage(): void {
  try {
    window.localStorage.removeItem(TOKEN_KEY);
    window.localStorage.removeItem(PROFILE_KEY);
  } catch {
    // Ignore storage errors.
  }
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient();
  const [token, setToken] = useState<string | null>(() => readStoredToken());
  const [profile, setProfile] = useState<UserProfile | null>(() =>
    readStoredProfile(),
  );
  const [isRestoring, setIsRestoring] = useState<boolean>(() =>
    Boolean(readStoredToken()),
  );

  const logout = useCallback(() => {
    apiClient.setToken(null);
    clearStorage();
    setToken(null);
    setProfile(null);
    queryClient.clear();
  }, [queryClient]);

  useEffect(() => {
    apiClient.setUnauthorizedHandler(logout);
    return () => apiClient.setUnauthorizedHandler(null);
  }, [logout]);

  useEffect(() => {
    const savedToken = readStoredToken();
    if (!savedToken) {
      apiClient.setToken(null);
      return;
    }

    let cancelled = false;
    apiClient.setToken(savedToken);

    apiClient
      .get<UserProfile>('/profile')
      .then((freshProfile) => {
        if (cancelled) return;
        setToken(savedToken);
        setProfile(freshProfile);
        writeProfile(freshProfile);
      })
      .catch(() => {
        if (cancelled) return;
        apiClient.setToken(null);
        clearStorage();
        setToken(null);
        setProfile(null);
      })
      .finally(() => {
        if (!cancelled) setIsRestoring(false);
      });

    return () => {
      cancelled = true;
    };
  }, []);

  const applySession = useCallback(
    (session: AuthSession) => {
      apiClient.setToken(session.token);
      writeSession(session);
      setToken(session.token);
      setProfile(session.profile);
      queryClient.clear();
    },
    [queryClient],
  );

  const login = useCallback(
    async (input: LoginRequest) => {
      const session = await apiClient.post<AuthSession>('/auth/login', input);
      applySession(session);
      return session.profile;
    },
    [applySession],
  );

  const register = useCallback(
    async (input: RegisterRequest) => {
      const session = await apiClient.post<AuthSession>(
        '/auth/register',
        input,
      );
      applySession(session);
      return session.profile;
    },
    [applySession],
  );

  const updateProfileName = useCallback(async (name: string) => {
    const updated = await apiClient.put<UserProfile>('/profile', { name });
    setProfile(updated);
    writeProfile(updated);
    return updated;
  }, []);

  const refreshProfile = useCallback(async () => {
    if (!apiClient.getToken()) return null;
    const fresh = await apiClient.get<UserProfile>('/profile');
    setProfile(fresh);
    writeProfile(fresh);
    return fresh;
  }, []);

  const value = useMemo<AuthContextValue>(() => {
    const isAuthenticated = Boolean(token && profile);
    const canAuthor =
      profile?.role === 'CREATOR' || profile?.role === 'TEACHER';
    const isTeacher = profile?.role === 'TEACHER';
    const isDemoAccount = Boolean(
      profile?.email && DEMO_EMAILS.has(profile.email),
    );
    return {
      profile,
      token,
      isRestoring,
      isAuthenticated,
      canAuthor,
      isTeacher,
      isDemoAccount,
      login,
      register,
      logout,
      updateProfileName,
      refreshProfile,
    };
  }, [
    token,
    profile,
    isRestoring,
    login,
    register,
    logout,
    updateProfileName,
    refreshProfile,
  ]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) {
    throw new Error('useAuth doit être utilisé dans un AuthProvider.');
  }
  return ctx;
}
