'use client';

import React, { createContext, useContext, useEffect, useState } from 'react';
import { AdminUser, AuthLoginResponse } from './types';
import { apiFetch, clearStoredTokens, getStoredToken, setStoredToken } from './api';

interface AuthContextType {
  user: AdminUser | null;
  token: string | null;
  isLoading: boolean;
  login: (username: string, password: string) => Promise<AdminUser>;
  logout: () => void;
}

const AuthContext = createContext<AuthContextType | undefined>(undefined);

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const [user, setUser] = useState<AdminUser | null>(null);
  const [token, setToken] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(true);

  useEffect(() => {
    try {
      const storedToken = getStoredToken();
      const storedUserStr = localStorage.getItem('guestflow_admin_user');
      if (storedToken && storedUserStr) {
        const parsedUser = JSON.parse(storedUserStr) as AdminUser;
        if (parsedUser.role === 'admin') {
          setToken(storedToken);
          setUser(parsedUser);
        } else {
          clearStoredTokens();
        }
      }
    } catch {
      clearStoredTokens();
    } finally {
      setIsLoading(false);
    }
  }, []);

  const login = async (username: string, password: string): Promise<AdminUser> => {
    const res = await apiFetch<AuthLoginResponse>('/public/accounts/login/', {
      method: 'POST',
      body: JSON.stringify({ username, password }),
    });

    // STRICT ROLE ENFORCEMENT: Only 'admin' role allowed
    if (res.role !== 'admin') {
      clearStoredTokens();
      throw new Error('Access Denied: Only platform administrators are permitted to sign in to this portal.');
    }

    const adminUser: AdminUser = {
      user_id: res.user_id,
      username: res.username,
      full_name: res.full_name || res.username,
      role: 'admin',
      schema_name: res.schema_name,
      permissions: res.permissions,
    };

    setStoredToken(res.access, res.refresh);
    localStorage.setItem('guestflow_admin_user', JSON.stringify(adminUser));
    setToken(res.access);
    setUser(adminUser);

    return adminUser;
  };

  const logout = () => {
    clearStoredTokens();
    setUser(null);
    setToken(null);
    if (typeof window !== 'undefined') {
      window.location.href = '/login';
    }
  };

  return (
    <AuthContext.Provider value={{ user, token, isLoading, login, logout }}>
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
}
