'use client';

import React, { useEffect, useState } from 'react';
import { 
  Database, 
  Cpu, 
  RefreshCw, 
  CheckCircle2, 
  AlertTriangle,
  Layers,
  Radio
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { SystemMonitoringData } from '@/lib/types';
import { formatDateTime } from '@/lib/utils';

export default function AdminSystemStatusPage() {
  const [data, setData] = useState<SystemMonitoringData | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastChecked, setLastChecked] = useState<Date>(new Date());
  const [error, setError] = useState<string | null>(null);

  const fetchStatus = async () => {
    try {
      setError(null);
      const res = await apiFetch<SystemMonitoringData>('/public/tenants/monitoring/');
      setData(res);
      setLastChecked(new Date());
    } catch (err: any) {
      setError(err.message || 'Failed to query system health endpoint.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchStatus();
    // Poll every 30 seconds
    const interval = setInterval(fetchStatus, 30000);
    return () => clearInterval(interval);
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchStatus();
  };

  return (
    <div className="space-y-8">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            System & Infrastructure Monitoring
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Real-time telemetry, PostgreSQL schema counts, and Celery task broker status
          </p>
        </div>

        <div className="flex items-center gap-3">
          <div className="text-xs text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5 font-mono">
            <Radio className="w-3.5 h-3.5 text-emerald-500 animate-pulse" />
            <span>Last checked: {lastChecked.toLocaleTimeString()}</span>
          </div>
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Poll Now</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertTriangle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Main Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
        {/* Database Health Card */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-6">
          <div className="flex items-center justify-between pb-4 border-b border-gray-100 dark:border-charcoal-700">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-blue-50 dark:bg-blue-900/40 text-blue-600 dark:text-blue-400">
                <Database className="w-5 h-5" />
              </div>
              <div>
                <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  PostgreSQL 16 Multi-Tenant
                </h2>
                <p className="text-xs text-gray-500 dark:text-charcoal-300">
                  Primary relational storage & schema-per-tenant isolation
                </p>
              </div>
            </div>
            <span className="flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50">
              <CheckCircle2 className="w-3.5 h-3.5" />
              <span>Connected</span>
            </span>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
              <span className="text-xs text-gray-400 font-medium">Query Ping Latency</span>
              <p className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 mt-1 font-mono">
                {isLoading ? '...' : `${data?.database.latency_ms ?? 0} ms`}
              </p>
              <span className="text-[10px] text-emerald-600 dark:text-emerald-400 font-medium">
                Optimal sub-10ms response
              </span>
            </div>

            <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
              <span className="text-xs text-gray-400 font-medium">Active PostgreSQL Schemas</span>
              <p className="text-2xl font-extrabold text-brand-600 dark:text-brand-400 mt-1 font-mono">
                {isLoading ? '...' : (data?.database.total_schemas ?? 0)}
              </p>
              <span className="text-[10px] text-gray-500 dark:text-charcoal-300">
                Public + Organizer schemas
              </span>
            </div>
          </div>

          <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 text-xs space-y-2">
            <div className="flex justify-between text-gray-500 dark:text-charcoal-300">
              <span>Database Server:</span>
              <span className="font-mono font-medium text-gray-900 dark:text-charcoal-100">
                PostgreSQL 16 Alpine
              </span>
            </div>
            <div className="flex justify-between text-gray-500 dark:text-charcoal-300">
              <span>Tenant Model:</span>
              <span className="font-mono font-medium text-gray-900 dark:text-charcoal-100">
                django-tenants (Schema-per-Tenant)
              </span>
            </div>
            <div className="flex justify-between text-gray-500 dark:text-charcoal-300">
              <span>Server Local Time:</span>
              <span className="font-mono text-gray-900 dark:text-charcoal-100">
                {formatDateTime(data?.server_time)}
              </span>
            </div>
          </div>
        </div>

        {/* Worker Queue Card */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-6">
          <div className="flex items-center justify-between pb-4 border-b border-gray-100 dark:border-charcoal-700">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-amber-50 dark:bg-amber-900/40 text-amber-600 dark:text-amber-400">
                <Cpu className="w-5 h-5" />
              </div>
              <div>
                <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  Background Tasks & Celery
                </h2>
                <p className="text-xs text-gray-500 dark:text-charcoal-300">
                  Asynchronous schema migrations & messaging queue
                </p>
              </div>
            </div>
            <span
              className={`flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold capitalize ${
                data?.celery.status === 'online'
                  ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50'
                  : 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 border border-amber-200/50'
              }`}
            >
              <CheckCircle2 className="w-3.5 h-3.5" />
              <span>{data?.celery.status || 'Checking...'}</span>
            </span>
          </div>

          <div className="grid grid-cols-2 gap-4">
            <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
              <span className="text-xs text-gray-400 font-medium">Message Broker</span>
              <p className="text-lg font-bold text-gray-900 dark:text-charcoal-100 mt-1">
                {data?.celery.broker || 'RabbitMQ 3.13'}
              </p>
              <span className="text-[10px] text-gray-500 dark:text-charcoal-300">
                AMQP Port 5672 / 15672
              </span>
            </div>

            <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
              <span className="text-xs text-gray-400 font-medium">Worker Status</span>
              <p className="text-lg font-bold text-emerald-600 dark:text-emerald-400 mt-1 capitalize">
                {data?.celery.status || 'Checking...'}
              </p>
              <span className="text-[10px] text-gray-500 dark:text-charcoal-300">
                Ready for async workloads
              </span>
            </div>
          </div>

          <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 text-xs space-y-2">
            <div className="flex justify-between text-gray-500 dark:text-charcoal-300">
              <span>Task Concurrency:</span>
              <span className="font-mono font-medium text-gray-900 dark:text-charcoal-100">
                Celery 5.6 prefork
              </span>
            </div>
            <div className="flex justify-between text-gray-500 dark:text-charcoal-300">
              <span>Primary Tasks:</span>
              <span className="font-mono text-gray-900 dark:text-charcoal-100">
                provision_tenant_schema, notifications
              </span>
            </div>
          </div>
        </div>
      </div>

      {/* Tenant Provisioning Lifecycle Breakdown */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
        <div className="flex items-center gap-2.5 pb-2 border-b border-gray-100 dark:border-charcoal-700">
          <Layers className="w-5 h-5 text-brand-600 dark:text-brand-400" />
          <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
            Tenant Provisioning Health Breakdown
          </h2>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
          <div className="p-4 rounded-xl bg-emerald-50/50 dark:bg-emerald-950/20 border border-emerald-100 dark:border-emerald-900/40 text-center">
            <span className="text-xs font-semibold text-emerald-700 dark:text-emerald-400 uppercase tracking-wider">
              Ready / Live
            </span>
            <p className="text-3xl font-extrabold text-emerald-700 dark:text-emerald-300 mt-2 font-mono">
              {data?.tenants.provisioning.ready ?? 0}
            </p>
            <span className="text-[11px] text-emerald-600 dark:text-emerald-400/80">
              Fully operational
            </span>
          </div>

          <div className="p-4 rounded-xl bg-amber-50/50 dark:bg-amber-950/20 border border-amber-100 dark:border-amber-900/40 text-center">
            <span className="text-xs font-semibold text-amber-700 dark:text-amber-400 uppercase tracking-wider">
              Pending
            </span>
            <p className="text-3xl font-extrabold text-amber-700 dark:text-amber-300 mt-2 font-mono">
              {data?.tenants.provisioning.pending ?? 0}
            </p>
            <span className="text-[11px] text-amber-600 dark:text-amber-400/80">
              Queued for worker
            </span>
          </div>

          <div className="p-4 rounded-xl bg-blue-50/50 dark:bg-blue-950/20 border border-blue-100 dark:border-blue-900/40 text-center">
            <span className="text-xs font-semibold text-blue-700 dark:text-blue-400 uppercase tracking-wider">
              Provisioning
            </span>
            <p className="text-3xl font-extrabold text-blue-700 dark:text-blue-300 mt-2 font-mono">
              {data?.tenants.provisioning.provisioning ?? 0}
            </p>
            <span className="text-[11px] text-blue-600 dark:text-blue-400/80">
              Running migrations
            </span>
          </div>

          <div className="p-4 rounded-xl bg-rose-50/50 dark:bg-rose-950/20 border border-rose-100 dark:border-rose-900/40 text-center">
            <span className="text-xs font-semibold text-rose-700 dark:text-rose-400 uppercase tracking-wider">
              Failed
            </span>
            <p className="text-3xl font-extrabold text-rose-700 dark:text-rose-300 mt-2 font-mono">
              {data?.tenants.provisioning.failed ?? 0}
            </p>
            <span className="text-[11px] text-rose-600 dark:text-rose-400/80">
              Requires attention
            </span>
          </div>
        </div>
      </div>
    </div>
  );
}

