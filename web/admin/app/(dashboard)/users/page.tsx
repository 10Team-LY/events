'use client';

import React, { useEffect, useState } from 'react';
import { 
  UserCog, 
  Search, 
  Filter, 
  RefreshCw, 
  AlertCircle, 
  ShieldCheck, 
  Shield, 
  Users 
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { UserOverviewItem } from '@/lib/types';
import { formatDate } from '@/lib/utils';

export default function AdminUsersOverviewPage() {
  const [users, setUsers] = useState<UserOverviewItem[]>([]);
  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState<'all' | 'admin' | 'owner' | 'staff'>('all');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchUsers = async () => {
    try {
      setError(null);
      let endpoint = '/public/admin/users/';
      const params = new URLSearchParams();
      if (search) params.append('search', search);
      if (roleFilter !== 'all') params.append('role', roleFilter);
      const queryString = params.toString();
      if (queryString) endpoint += `?${queryString}`;

      const res = await apiFetch<{ results: UserOverviewItem[] } | UserOverviewItem[]>(endpoint);
      const list = Array.isArray(res) ? res : (res.results || []);
      setUsers(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch platform users directory.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    const timer = setTimeout(() => {
      fetchUsers();
    }, 300);
    return () => clearTimeout(timer);
  }, [search, roleFilter]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchUsers();
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Platform Users Directory
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Global directory of user accounts across the public platform and all organizer tenant schemas
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Search & Filters */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex flex-col sm:flex-row items-center justify-between gap-4">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search username, phone, or tenant..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>

        <div className="flex items-center gap-2 w-full sm:w-auto">
          <Filter className="w-4 h-4 text-gray-400 shrink-0" />
          <div className="flex items-center gap-1 bg-gray-100 dark:bg-charcoal-800 p-1 rounded-xl text-xs font-medium">
            {(['all', 'admin', 'owner', 'staff'] as const).map((filter) => (
              <button
                key={filter}
                onClick={() => setRoleFilter(filter)}
                className={`px-3 py-1 rounded-lg capitalize transition-colors ${
                  roleFilter === filter
                    ? 'bg-white dark:bg-charcoal-700 text-brand-600 dark:text-brand-300 font-semibold shadow-xs'
                    : 'text-gray-500 dark:text-charcoal-300 hover:text-gray-900 dark:hover:text-charcoal-100'
                }`}
              >
                {filter}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Users Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">User Account</th>
                <th className="py-3 px-6">Role</th>
                <th className="py-3 px-6">Contact Phone / Email</th>
                <th className="py-3 px-6">Tenant Organization</th>
                <th className="py-3 px-6">Postgres Schema</th>
                <th className="py-3 px-6">Created On</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={6} className="py-12 text-center text-gray-400">
                    Querying global user directory...
                  </td>
                </tr>
              ) : users.length === 0 ? (
                <tr>
                  <td colSpan={6} className="py-12 text-center text-gray-400">
                    No user accounts match the search criteria.
                  </td>
                </tr>
              ) : (
                users.map((u) => (
                  <tr key={`${u.schema_name}-${u.id}`} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-4 px-6">
                      <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-full bg-brand-50 dark:bg-brand-900/40 text-brand-700 dark:text-brand-300 font-bold text-xs flex items-center justify-center shrink-0">
                          {u.username ? u.username.slice(0, 1).toUpperCase() : 'U'}
                        </div>
                        <div className="flex flex-col">
                          <span className="font-semibold text-gray-900 dark:text-charcoal-100">
                            {u.username}
                          </span>
                          <span className="text-[10px] text-gray-400 font-mono">
                            ID: #{u.id}
                          </span>
                        </div>
                      </div>
                    </td>

                    <td className="py-4 px-6">
                      <span
                        className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${
                          u.role === 'admin'
                            ? 'bg-purple-50 dark:bg-purple-950/40 text-purple-600 dark:text-purple-400 border border-purple-200/50'
                            : u.role === 'owner'
                            ? 'bg-blue-50 dark:bg-blue-950/40 text-blue-600 dark:text-blue-400 border border-blue-200/50'
                            : 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 border border-amber-200/50'
                        }`}
                      >
                        {u.role === 'admin' ? <ShieldCheck className="w-3 h-3" /> : <Shield className="w-3 h-3" />}
                        <span>{u.role}</span>
                      </span>
                    </td>

                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="text-gray-900 dark:text-charcoal-100 font-mono">
                          {u.phone || '—'}
                        </span>
                        {u.email && (
                          <span className="text-[11px] text-gray-400">
                            {u.email}
                          </span>
                        )}
                      </div>
                    </td>

                    <td className="py-4 px-6 font-semibold text-gray-900 dark:text-charcoal-100">
                      {u.tenant_name || 'Platform (Public)'}
                    </td>

                    <td className="py-4 px-6 font-mono text-brand-600 dark:text-brand-400">
                      {u.schema_name}
                    </td>

                    <td className="py-4 px-6 text-gray-500 dark:text-charcoal-300">
                      {u.created_at ? formatDate(u.created_at) : '—'}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

