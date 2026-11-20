'use client';

import React, { useEffect, useState } from 'react';
import { 
  ShieldCheck, 
  Search, 
  Filter, 
  RefreshCw, 
  AlertCircle, 
  Terminal, 
  Eye, 
  X 
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { AuditLogItem } from '@/lib/types';
import { formatDateTime } from '@/lib/utils';

export default function AdminAuditLogsPage() {
  const [logs, setLogs] = useState<AuditLogItem[]>([]);
  const [actionFilter, setActionFilter] = useState('');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [selectedLog, setSelectedLog] = useState<AuditLogItem | null>(null);

  const fetchAuditLogs = async () => {
    try {
      setError(null);
      let endpoint = '/public/admin/audit-logs/';
      if (actionFilter) {
        endpoint += `?action=${encodeURIComponent(actionFilter)}`;
      }
      const res = await apiFetch<{ results: AuditLogItem[] } | AuditLogItem[]>(endpoint);
      const list = Array.isArray(res) ? res : (res.results || []);
      setLogs(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch platform audit logs.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchAuditLogs();
  }, [actionFilter]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchAuditLogs();
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Platform Security & Audit Trail
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Immutable log of all Super Admin operations, schema deletions, plan adjustments, and security events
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

      {/* Filter Bar */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex items-center justify-between">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={actionFilter}
            onChange={(e) => setActionFilter(e.target.value)}
            placeholder="Filter by action (e.g. delete, subscription)..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>

        <span className="text-xs text-gray-400 font-mono">
          Logged Events: {logs.length}
        </span>
      </div>

      {/* Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Timestamp</th>
                <th className="py-3 px-6">Admin User</th>
                <th className="py-3 px-6">Action Executed</th>
                <th className="py-3 px-6">Target Entity</th>
                <th className="py-3 px-6">Target ID</th>
                <th className="py-3 px-6">IP Address</th>
                <th className="py-3 px-6 text-right">Details</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    Querying immutable audit log storage...
                  </td>
                </tr>
              ) : logs.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    No audit records found matching the filter.
                  </td>
                </tr>
              ) : (
                logs.map((log) => (
                  <tr key={log.id} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-4 px-6 font-mono text-gray-500 dark:text-charcoal-300 text-[11px]">
                      {formatDateTime(log.created_at)}
                    </td>

                    <td className="py-4 px-6 font-bold text-gray-900 dark:text-charcoal-100">
                      {log.admin_username || 'System'}
                    </td>

                    <td className="py-4 px-6">
                      <span className="inline-flex items-center px-2.5 py-0.5 rounded-lg text-xs font-mono font-bold bg-brand-50 dark:bg-brand-900/30 text-brand-700 dark:text-brand-300">
                        {log.action}
                      </span>
                    </td>

                    <td className="py-4 px-6 font-medium text-gray-700 dark:text-charcoal-200 capitalize">
                      {log.target_type}
                    </td>

                    <td className="py-4 px-6 font-mono text-[11px] text-gray-500 truncate max-w-[120px]">
                      {log.target_id || '—'}
                    </td>

                    <td className="py-4 px-6 font-mono text-[11px] text-gray-400">
                      {log.ip_address || '127.0.0.1'}
                    </td>

                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => setSelectedLog(log)}
                        className="p-1.5 rounded-lg text-gray-500 hover:text-gray-900 dark:text-charcoal-300 dark:hover:text-charcoal-100 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
                        title="View JSON Details"
                      >
                        <Eye className="w-4 h-4" />
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Details Modal */}
      {selectedLog && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-lg bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-4">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Audit Record #{selectedLog.id}
              </h3>
              <button
                onClick={() => setSelectedLog(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="space-y-3 text-xs">
              <div className="flex justify-between">
                <span className="text-gray-400">Action:</span>
                <span className="font-mono font-bold text-brand-600 dark:text-brand-400">{selectedLog.action}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-400">Admin User:</span>
                <span className="font-semibold text-gray-900 dark:text-charcoal-100">{selectedLog.admin_username}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-gray-400">Target Type / ID:</span>
                <span className="font-mono text-gray-900 dark:text-charcoal-100">{selectedLog.target_type} ({selectedLog.target_id})</span>
              </div>

              <div>
                <span className="text-gray-400 block mb-1">Payload Details:</span>
                <pre className="p-3 rounded-xl bg-gray-900 text-gray-100 font-mono text-[11px] overflow-x-auto max-h-60">
                  {JSON.stringify(selectedLog.details, null, 2)}
                </pre>
              </div>
            </div>

            <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex justify-end">
              <button
                type="button"
                onClick={() => setSelectedLog(null)}
                className="px-4 py-2 rounded-xl bg-gray-900 dark:bg-charcoal-700 text-white text-xs font-semibold"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

