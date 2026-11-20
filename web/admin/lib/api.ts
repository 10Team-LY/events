const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || '/api';

export class ApiError extends Error {
  status: number;
  data: any;

  constructor(message: string, status: number, data: any) {
    super(message);
    this.name = 'ApiError';
    this.status = status;
    this.data = data;
  }
}

export function getStoredToken(): string | null {
  if (typeof window === 'undefined') return null;
  return localStorage.getItem('guestflow_admin_access_token');
}

export function setStoredToken(access: string, refresh?: string): void {
  if (typeof window === 'undefined') return;
  localStorage.setItem('guestflow_admin_access_token', access);
  if (refresh) {
    localStorage.setItem('guestflow_admin_refresh_token', refresh);
  }
}

export function clearStoredTokens(): void {
  if (typeof window === 'undefined') return;
  localStorage.removeItem('guestflow_admin_access_token');
  localStorage.removeItem('guestflow_admin_refresh_token');
  localStorage.removeItem('guestflow_admin_user');
}

export async function apiFetch<T>(
  endpoint: string,
  options: RequestInit = {}
): Promise<T> {
  const token = getStoredToken();
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...(options.headers as Record<string, string>),
  };

  if (token && !headers['Authorization']) {
    headers['Authorization'] = `Bearer ${token}`;
  }

  const cleanEndpoint = endpoint.startsWith('/') ? endpoint : `/${endpoint}`;
  const normalizedEndpoint = cleanEndpoint.includes('?')
    ? cleanEndpoint.replace(/([^/])\?/, '$1/?')
    : cleanEndpoint.endsWith('/')
    ? cleanEndpoint
    : `${cleanEndpoint}/`;
  const url = `${API_BASE_URL}${normalizedEndpoint}`;


  try {
    const response = await fetch(url, {
      ...options,
      headers,
    });

    if (response.status === 204) {
      return {} as T;
    }

    const data = await response.json().catch(() => null);

    if (!response.ok) {
      if (response.status === 401) {
        clearStoredTokens();
        if (typeof window !== 'undefined' && !window.location.pathname.includes('/login')) {
          window.location.href = '/login?error=session_expired';
        }
      }

      const errorMessage =
        data?.detail ||
        data?.error ||
        data?.message ||
        (typeof data === 'object' && data ? Object.values(data).flat().join(', ') : null) ||
        `Request failed with status ${response.status}`;

      throw new ApiError(errorMessage, response.status, data);
    }

    return data as T;
  } catch (error: any) {
    if (error instanceof ApiError) {
      throw error;
    }
    throw new ApiError(error.message || 'Network connection failed', 0, null);
  }
}

