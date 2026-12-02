'use client';

import React, { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth';
import { Sun, Moon, LogOut, ShieldCheck, Activity } from 'lucide-react';

export function AdminHeader() {
  const { user, logout } = useAuth();
  const [isDark, setIsDark] = useState(false);

  useEffect(() => {
    const isDarkMode = 
      localStorage.getItem('guestflow_theme') === 'dark' ||
      (!('guestflow_theme' in localStorage) && window.matchMedia('(prefers-color-scheme: dark)').matches);
    setIsDark(isDarkMode);
    if (isDarkMode) {
      document.documentElement.classList.add('dark');
    } else {
      document.documentElement.classList.remove('dark');
    }
  }, []);

  const toggleTheme = () => {
    if (isDark) {
      document.documentElement.classList.remove('dark');
      localStorage.setItem('guestflow_theme', 'light');
      setIsDark(false);
    } else {
      document.documentElement.classList.add('dark');
      localStorage.setItem('guestflow_theme', 'dark');
      setIsDark(true);
    }
  };

  return (
    <header className="h-16 bg-white dark:bg-charcoal-850 border-b border-gray-200 dark:border-charcoal-700 px-8 flex items-center justify-between sticky top-0 z-30 transition-colors duration-200">
      {/* Left Status Indicator */}
      <div className="flex items-center gap-3">
        <div className="flex items-center gap-2 px-3 py-1.5 rounded-full bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800/60 text-emerald-700 dark:text-emerald-400 text-xs font-medium">
          <span className="relative flex h-2 w-2">
            <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
            <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
          </span>
          <span>API Connected</span>
        </div>
        <span className="text-gray-300 dark:text-charcoal-700">|</span>
        <span className="text-xs text-gray-500 dark:text-charcoal-300 font-mono">
          Public Schema
        </span>
      </div>

      {/* Right User & Actions */}
      <div className="flex items-center gap-4">
        {/* Theme Toggle */}
        <button
          onClick={toggleTheme}
          aria-label="Toggle theme"
          className="p-2 rounded-xl text-gray-500 dark:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
        >
          {isDark ? <Sun className="w-4 h-4 text-amber-400" /> : <Moon className="w-4 h-4 text-gray-600" />}
        </button>

        <div className="h-6 w-px bg-gray-200 dark:bg-charcoal-700" />

        {/* Admin User Info */}
        <div className="flex items-center gap-3">
          <div className="w-8 h-8 rounded-full bg-brand-100 dark:bg-brand-900/60 border border-brand-200 dark:border-brand-700/60 flex items-center justify-center text-brand-700 dark:text-brand-300 font-bold text-xs">
            {user?.username?.slice(0, 2).toUpperCase() || 'AD'}
          </div>
          <div className="flex flex-col text-left">
            <span className="text-xs font-semibold text-gray-900 dark:text-charcoal-100 leading-tight">
              {user?.username || 'Platform Admin'}
            </span>
            <span className="text-[10px] text-gray-400 dark:text-charcoal-300 font-mono">
              Root Superuser
            </span>
          </div>
        </div>

        {/* Logout Button */}
        <button
          onClick={logout}
          title="Sign out of Admin Portal"
          className="flex items-center gap-1.5 px-3 py-1.5 rounded-xl text-xs font-medium text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/40 border border-transparent hover:border-rose-200 dark:hover:border-rose-900/50 transition-all duration-150"
        >
          <LogOut className="w-3.5 h-3.5" />
          <span>Logout</span>
        </button>
      </div>
    </header>
  );
}

