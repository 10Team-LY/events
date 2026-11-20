'use client';

import React, { useEffect } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import { useAuth } from '@/lib/auth';
import { ShieldAlert, Loader2, LogOut } from 'lucide-react';

export function AdminAuthGuard({ children }: { children: React.ReactNode }) {
  const { user, isLoading, logout } = useAuth();
  const router = useRouter();
  const pathname = usePathname();

  useEffect(() => {
    if (!isLoading && !user && pathname !== '/login') {
      router.replace('/login');
    }
  }, [user, isLoading, pathname, router]);

  if (isLoading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50 dark:bg-charcoal-900 transition-colors">
        <div className="flex flex-col items-center gap-3 p-8 rounded-2xl bg-white dark:bg-charcoal-850 shadow-card dark:shadow-card-dark border border-gray-100 dark:border-charcoal-700">
          <Loader2 className="w-8 h-8 text-brand-600 dark:text-brand-400 animate-spin" />
          <span className="text-sm font-medium text-gray-600 dark:text-charcoal-200">
            Verifying Super Admin Session...
          </span>
        </div>
      </div>
    );
  }

  // Bypass guard for login page
  if (pathname === '/login') {
    return <>{children}</>;
  }

  if (!user) {
    return null;
  }

  if (user.role !== 'admin') {
    return (
      <div className="min-h-screen flex items-center justify-center bg-gray-50 dark:bg-charcoal-900 p-6">
        <div className="max-w-md w-full bg-white dark:bg-charcoal-850 border border-rose-200 dark:border-rose-900/60 rounded-2xl p-8 shadow-card dark:shadow-card-dark text-center space-y-5">
          <div className="w-14 h-14 rounded-full bg-rose-50 dark:bg-rose-950/50 border border-rose-200 dark:border-rose-900 flex items-center justify-center mx-auto text-rose-600 dark:text-rose-400">
            <ShieldAlert className="w-7 h-7" />
          </div>
          <div>
            <h2 className="text-lg font-bold text-gray-900 dark:text-charcoal-100">
              Access Denied
            </h2>
            <p className="text-sm text-gray-500 dark:text-charcoal-200 mt-2 leading-relaxed">
              This portal is strictly restricted to platform administrators. Your account (<code className="font-mono text-brand-600 dark:text-brand-400">{user.username}</code>) does not have root privileges.
            </p>
          </div>
          <button
            onClick={logout}
            className="w-full py-2.5 px-4 rounded-xl bg-gray-900 hover:bg-black dark:bg-charcoal-700 dark:hover:bg-charcoal-800 text-white font-medium text-sm transition-colors flex items-center justify-center gap-2"
          >
            <LogOut className="w-4 h-4" />
            <span>Sign Out</span>
          </button>
        </div>
      </div>
    );
  }

  return <>{children}</>;
}

