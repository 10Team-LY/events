'use client';

import React, { useEffect, useState } from 'react';
import { 
  Layers, 
  Radio, 
  RefreshCw, 
  CheckCircle2, 
  AlertTriangle, 
  Activity, 
  Cpu, 
  HardDrive, 
  ArrowDownRight, 
  ArrowUpRight 
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { RabbitMQMonitoringData } from '@/lib/types';

export default function RabbitMQMonitoringPage() {
  const [data, setData] = useState<RabbitMQMonitoringData | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [lastUpdated, setLastUpdated] = useState<Date>(new Date());
  const [error, setError] = useState<string | null>(null);

  const fetchRabbitData = async () => {
    try {
      setError(null);
      const res = await apiFetch<RabbitMQMonitoringData>('/public/admin/monitoring/rabbitmq/');
      setData(res);
      setLastUpdated(new Date());
    } catch (err: any) {
      setError(err.message || 'Failed to fetch RabbitMQ telemetry.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchRabbitData();
    const timer = setInterval(fetchRabbitData, 15000); // Poll every 15s
    return () => clearInterval(timer);
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchRabbitData();
  };

  const isOnline = data?.status === 'online';

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            RabbitMQ Broker Telemetry
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Real-time AMQP message queues, delivery throughput, ready messages, and consumer saturation
          </p>
        </div>

        <div className="flex items-center gap-3">
          <div className="text-xs text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5 font-mono">
            <Radio className={`w-3.5 h-3.5 ${isOnline ? 'text-emerald-500 animate-pulse' : 'text-rose-500'}`} />
            <span>Poll: {lastUpdated.toLocaleTimeString()}</span>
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

      {/* Cluster Status Banner */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="w-12 h-12 rounded-2xl bg-amber-50 dark:bg-amber-900/40 text-amber-600 dark:text-amber-400 flex items-center justify-center shrink-0">
            <Layers className="w-6 h-6" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <h2 className="text-lg font-bold text-gray-900 dark:text-charcoal-100">
                {data?.cluster_name || 'RabbitMQ Cluster'}
              </h2>
              <span
                className={`inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[11px] font-bold uppercase tracking-wider ${
                  isOnline
                    ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50'
                    : 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border border-rose-200/50'
                }`}
              >
                <CheckCircle2 className="w-3 h-3" />
                <span>{data?.status || 'Unknown'}</span>
              </span>
            </div>
            <p className="text-xs text-gray-500 dark:text-charcoal-300 mt-0.5 font-mono">
              Node: {data?.node || 'rabbit@guestflow-rabbitmq'} • Version: {data?.version || '3.13'}
            </p>
          </div>
        </div>

        <div className="flex items-center gap-3 text-xs font-mono">
          <span className="px-3 py-1.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-gray-700 dark:text-charcoal-200">
            AMQP 5672
          </span>
          <span className="px-3 py-1.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-gray-700 dark:text-charcoal-200">
            Management 15672
          </span>
        </div>
      </div>

      {/* KPI Cards Grid */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-4">
        {/* Messages Ready */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300">
            Ready Messages
          </span>
          <p className="text-2xl font-extrabold text-amber-600 dark:text-amber-400 mt-1 font-mono">
            {isLoading ? '...' : (data?.queue_totals?.messages_ready ?? 0)}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Awaiting workers</span>
        </div>

        {/* Messages Unacked */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300">
            Unacked Messages
          </span>
          <p className="text-2xl font-extrabold text-blue-600 dark:text-blue-400 mt-1 font-mono">
            {isLoading ? '...' : (data?.queue_totals?.messages_unacknowledged ?? 0)}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Processing in flight</span>
        </div>

        {/* Consumers */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300">
            Active Consumers
          </span>
          <p className="text-2xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-1 font-mono">
            {isLoading ? '...' : (data?.object_totals?.consumers ?? 0)}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Connected worker channels</span>
        </div>

        {/* Queues */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300">
            Total Queues
          </span>
          <p className="text-2xl font-extrabold text-brand-600 dark:text-brand-400 mt-1 font-mono">
            {isLoading ? '...' : (data?.object_totals?.queues ?? 0)}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Registered in vhost</span>
        </div>

        {/* Publish Rate */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1">
            <ArrowUpRight className="w-3 h-3 text-emerald-500" />
            <span>Publish Rate</span>
          </span>
          <p className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 mt-1 font-mono">
            {isLoading ? '...' : `${data?.message_stats?.publish_rate ?? 0}/s`}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Ingress messages</span>
        </div>

        {/* Deliver Rate */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1">
            <ArrowDownRight className="w-3 h-3 text-blue-500" />
            <span>Deliver Rate</span>
          </span>
          <p className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 mt-1 font-mono">
            {isLoading ? '...' : `${data?.message_stats?.deliver_rate ?? 0}/s`}
          </p>
          <span className="text-[10px] text-gray-400 mt-1 block">Egress to workers</span>
        </div>
      </div>

      {/* Live Queues Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="p-5 border-b border-gray-100 dark:border-charcoal-700 flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <Layers className="w-4 h-4 text-brand-600 dark:text-brand-400" />
            <h3 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
              Active AMQP Queues ({data?.queues.length || 0})
            </h3>
          </div>
          <span className="text-xs text-gray-400 font-mono">
            vhost: /
          </span>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Queue Name</th>
                <th className="py-3 px-6">State</th>
                <th className="py-3 px-6">Ready</th>
                <th className="py-3 px-6">Unacked</th>
                <th className="py-3 px-6">Total Messages</th>
                <th className="py-3 px-6">Consumers</th>
                <th className="py-3 px-6">Memory</th>
                <th className="py-3 px-6 text-right">Throughput</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={8} className="py-8 text-center text-gray-400">
                    Querying RabbitMQ Management API...
                  </td>
                </tr>
              ) : !data?.queues || data.queues.length === 0 ? (
                <tr>
                  <td colSpan={8} className="py-8 text-center text-gray-400">
                    No active queues found in default vhost.
                  </td>
                </tr>
              ) : (
                data.queues.map((q) => (
                  <tr key={q.name} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-3.5 px-6 font-mono font-bold text-brand-600 dark:text-brand-400">
                      {q.name}
                    </td>
                    <td className="py-3.5 px-6">
                      <span className="inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold capitalize bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400">
                        {q.state}
                      </span>
                    </td>
                    <td className="py-3.5 px-6 font-mono font-semibold text-amber-600 dark:text-amber-400">
                      {q.messages_ready}
                    </td>
                    <td className="py-3.5 px-6 font-mono text-blue-600 dark:text-blue-400">
                      {q.messages_unacknowledged}
                    </td>
                    <td className="py-3.5 px-6 font-mono font-bold text-gray-900 dark:text-charcoal-100">
                      {q.messages}
                    </td>
                    <td className="py-3.5 px-6 font-mono text-emerald-600 dark:text-emerald-400 font-semibold">
                      {q.consumers}
                    </td>
                    <td className="py-3.5 px-6 font-mono text-gray-500 dark:text-charcoal-300">
                      {q.memory_bytes ? `${Math.round(q.memory_bytes / 1024)} KB` : '—'}
                    </td>
                    <td className="py-3.5 px-6 text-right font-mono text-[11px] text-gray-500">
                      pub: {q.publish_rate}/s • del: {q.deliver_rate}/s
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

