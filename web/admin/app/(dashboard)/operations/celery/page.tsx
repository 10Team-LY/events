'use client';

import React, { useEffect, useState } from 'react';
import { 
  Cpu, 
  Radio, 
  RefreshCw, 
  CheckCircle2, 
  AlertTriangle, 
  Clock, 
  Layers, 
  ListOrdered,
  Activity,
  Terminal
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { CeleryMonitoringData } from '@/lib/types';

export default function CeleryMonitoringPage() {
  const [data, setData] = useState<CeleryMonitoringData | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastChecked, setLastChecked] = useState<Date>(new Date());
  const [error, setError] = useState<string | null>(null);

  const fetchCeleryData = async () => {
    try {
      setError(null);
      const res = await apiFetch<CeleryMonitoringData>('/public/admin/monitoring/celery/');
      setData(res);
      setLastChecked(new Date());
    } catch (err: any) {
      setError(err.message || 'Failed to inspect Celery workers.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchCeleryData();
    const timer = setInterval(fetchCeleryData, 15000);
    return () => clearInterval(timer);
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchCeleryData();
  };

  const isOnline = data?.status === 'online';
  const totalConcurrency = data?.workers?.reduce((acc, w) => acc + (w.concurrency || 0), 0) ?? 0;
  const totalActiveTasks = data?.workers?.reduce((acc, w) => acc + (w.active_tasks_count || 0), 0) ?? 0;

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Celery Worker Fleet
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Real-time Celery worker processes, prefork concurrency pools, active task execution, and task catalog
          </p>
        </div>

        <div className="flex items-center gap-3">
          <div className="text-xs text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5 font-mono">
            <Radio className={`w-3.5 h-3.5 ${isOnline ? 'text-emerald-500 animate-pulse' : 'text-rose-500'}`} />
            <span>Inspect: {lastChecked.toLocaleTimeString()}</span>
          </div>
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Inspect Fleet</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertTriangle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* KPI Cards Grid */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300">
            Active Workers
          </span>
          <p className="text-3xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-1 font-mono">
            {isLoading ? '...' : (data?.total_workers ?? 0)}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Live cluster nodes</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300">
            Total Concurrency Slots
          </span>
          <p className="text-3xl font-extrabold text-brand-600 dark:text-brand-400 mt-1 font-mono">
            {isLoading ? '...' : totalConcurrency}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Prefork process workers</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300">
            Active Tasks Executing
          </span>
          <p className="text-3xl font-extrabold text-amber-600 dark:text-amber-400 mt-1 font-mono">
            {isLoading ? '...' : totalActiveTasks}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">In-flight workloads</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300">
            Fleet State
          </span>
          <p className="text-2xl font-bold mt-1.5 capitalize text-emerald-600 dark:text-emerald-400 font-mono">
            {isLoading ? '...' : (data?.status || 'Unknown')}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Inspect heartbeat healthy</span>
        </div>
      </div>

      {/* Workers Detail List */}
      <div className="space-y-4">
        {isLoading ? (
          <div className="p-12 text-center text-xs text-gray-400 bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700">
            Inspecting Celery worker processes via AMQP ping...
          </div>
        ) : !data?.workers || data.workers.length === 0 ? (
          <div className="p-12 text-center text-xs text-gray-400 bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700">
            No active Celery workers responded to inspect ping. Ensure backend-celery_worker-1 is running.
          </div>
        ) : (
          data.workers.map((worker) => (
            <div
              key={worker.name}
              className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-6"
            >
              {/* Worker Header */}
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b border-gray-100 dark:border-charcoal-700">
                <div className="flex items-center gap-3">
                  <div className="p-2.5 rounded-xl bg-brand-50 dark:bg-brand-900/40 text-brand-600 dark:text-brand-400">
                    <Cpu className="w-5 h-5" />
                  </div>
                  <div>
                    <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100 font-mono">
                      {worker.name}
                    </h3>
                    <p className="text-xs text-gray-500 dark:text-charcoal-300">
                      PID: {worker.pid || '—'} • Prefork Concurrency: {worker.concurrency || 16} slots
                    </p>
                  </div>
                </div>

                <div className="flex items-center gap-2">
                  <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50">
                    <CheckCircle2 className="w-3.5 h-3.5" />
                    <span>{worker.status}</span>
                  </span>
                </div>
              </div>

              {/* In-Flight Tasks Section */}
              <div className="space-y-3">
                <div className="flex items-center justify-between">
                  <span className="text-xs font-bold text-gray-700 dark:text-charcoal-200 flex items-center gap-1.5">
                    <Activity className="w-4 h-4 text-amber-500" />
                    <span>Active Executing Tasks ({worker.active_tasks?.length || 0})</span>
                  </span>
                </div>

                {worker.active_tasks?.length === 0 ? (
                  <div className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 text-xs text-gray-400 text-center font-mono">
                    Idle • No tasks currently executing on this worker node
                  </div>
                ) : (
                  <div className="divide-y divide-gray-100 dark:divide-charcoal-700 border border-gray-200 dark:border-charcoal-700 rounded-xl overflow-hidden">
                    {worker.active_tasks.map((task) => (
                      <div key={task.id} className="p-3 bg-gray-50/50 dark:bg-charcoal-800/30 flex items-center justify-between text-xs">
                        <div className="space-y-1">
                          <p className="font-mono font-bold text-brand-600 dark:text-brand-400">
                            {task.name}
                          </p>
                          <p className="font-mono text-[11px] text-gray-400">
                            ID: {task.id} • Args: {task.args || 'None'}
                          </p>
                        </div>
                        <span className="font-mono text-gray-500 text-[11px]">
                          Started: {new Date(task.time_start * 1000).toLocaleTimeString()}
                        </span>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* Registered Task Catalog */}
              <div className="space-y-3">
                <span className="text-xs font-bold text-gray-700 dark:text-charcoal-200 flex items-center gap-1.5">
                  <Terminal className="w-4 h-4 text-brand-500" />
                  <span>Registered Task Catalog ({worker.registered_tasks?.length || 0})</span>
                </span>
                <div className="flex flex-wrap gap-2">
                  {worker.registered_tasks?.map((taskName) => (
                    <span
                      key={taskName}
                      className="px-2.5 py-1 rounded-lg bg-gray-100 dark:bg-charcoal-800 text-[11px] font-mono text-gray-700 dark:text-charcoal-200 border border-gray-200 dark:border-charcoal-700"
                    >
                      {taskName}
                    </span>
                  ))}
                </div>
              </div>
            </div>
          ))
        )}
      </div>
    </div>
  );
}

