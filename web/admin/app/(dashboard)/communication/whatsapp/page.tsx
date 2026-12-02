'use client';

import React, { useEffect, useState } from 'react';
import { 
  MessageSquare, 
  RefreshCw, 
  CheckCircle2, 
  AlertTriangle, 
  Send, 
  Clock, 
  XCircle, 
  Radio, 
  Zap 
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { WhatsAppMonitoringData } from '@/lib/types';

export default function AdminWhatsAppMonitoringPage() {
  const [data, setData] = useState<WhatsAppMonitoringData | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchWhatsAppTelemetry = async () => {
    try {
      setError(null);
      const res = await apiFetch<WhatsAppMonitoringData>('/public/admin/communication/whatsapp/');
      setData(res);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch WhatsApp delivery metrics.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchWhatsAppTelemetry();
    const timer = setInterval(fetchWhatsAppTelemetry, 20000);
    return () => clearInterval(timer);
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchWhatsAppTelemetry();
  };

  const summary = data?.summary || {
    queued: 0,
    sent: 0,
    delivered: 0,
    read: 0,
    failed: 0,
    opted_out: 0,
    total_attempted: 0,
    success_rate: 100,
  };
  const tierLimits = data?.tier_limits || {
    quality_rating: 'GREEN',
    messaging_tier: 'TIER_250',
    used_today: 0,
    daily_cap: 250,
  };
  const perTenant = data?.per_tenant || [];
  const recentAlerts = data?.recent_alerts || [];
  const capPct = tierLimits.daily_cap > 0
    ? Math.min(100, Math.round((tierLimits.used_today / tierLimits.daily_cap) * 100))
    : 0;
  const qualityBadgeClass =
    tierLimits.quality_rating === 'RED'
      ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border-rose-200/50'
      : tierLimits.quality_rating === 'YELLOW'
        ? 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 border-amber-200/50'
        : 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border-emerald-200/50';

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            WhatsApp Delivery Telemetry
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Platform-wide WhatsApp invite dispatches, webhook delivery receipts, and failure rates
          </p>
        </div>

        <div className="flex items-center gap-3">
          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-sm disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Poll Telemetry</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertTriangle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Provider Status Banner */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div className="flex items-center gap-4">
          <div className="w-12 h-12 rounded-2xl bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 flex items-center justify-center shrink-0">
            <MessageSquare className="w-6 h-6" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <h2 className="text-lg font-bold text-gray-900 dark:text-charcoal-100">
                {data?.provider.name || 'WhatsApp Business API Gateway'}
              </h2>
              <span className="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[11px] font-bold uppercase tracking-wider bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50">
                <CheckCircle2 className="w-3 h-3" />
                <span>{data?.provider.status || 'Active'}</span>
              </span>
            </div>
            <p className="text-xs text-gray-500 dark:text-charcoal-300 mt-0.5 font-mono">
              Webhook Endpoint: /api/webhooks/whatsapp/ • Average Latency: {data?.provider.avg_latency_ms || 42}ms
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2 px-3 py-1.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs font-mono">
          <Zap className="w-3.5 h-3.5 text-amber-500" />
          <span>Success Rate: {summary.success_rate}%</span>
        </div>
      </div>

      {/* Metric Cards */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5">
            <Clock className="w-3.5 h-3.5 text-amber-500" />
            <span>Queued</span>
          </span>
          <p className="text-3xl font-extrabold text-amber-600 dark:text-amber-400 mt-2 font-mono">
            {isLoading ? '...' : summary.queued}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">In Celery task backlog</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5">
            <Send className="w-3.5 h-3.5 text-blue-500" />
            <span>Sent (In Flight)</span>
          </span>
          <p className="text-3xl font-extrabold text-blue-600 dark:text-blue-400 mt-2 font-mono">
            {isLoading ? '...' : summary.sent}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Transmitted to carrier</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5">
            <CheckCircle2 className="w-3.5 h-3.5 text-emerald-500" />
            <span>Delivered</span>
          </span>
          <p className="text-3xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-2 font-mono">
            {isLoading ? '...' : summary.delivered}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Receipt webhook verified</span>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm">
          <span className="text-xs font-medium text-gray-400 dark:text-charcoal-300 flex items-center gap-1.5">
            <XCircle className="w-3.5 h-3.5 text-rose-500" />
            <span>Failed</span>
          </span>
          <p className="text-3xl font-extrabold text-rose-600 dark:text-rose-400 mt-2 font-mono">
            {isLoading ? '...' : summary.failed}
          </p>
          <span className="text-[11px] text-gray-400 mt-1 block">Undeliverable or invalid phone</span>
        </div>
      </div>

      {/* Progress Breakdown */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
        <div className="flex items-center justify-between">
          <h3 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
            Dispatch Conversion Funnel
          </h3>
          <span className="text-xs font-mono text-gray-400">
            Total Dispatched: {summary.total_attempted}
          </span>
        </div>

        {/* Multi-colored bar */}
        <div className="h-4 w-full bg-gray-100 dark:bg-charcoal-800 rounded-full overflow-hidden flex">
          {summary.total_attempted > 0 ? (
            <>
              <div
                style={{ width: `${(summary.delivered / summary.total_attempted) * 100}%` }}
                className="bg-emerald-500 h-full"
                title={`Delivered: ${summary.delivered}`}
              />
              <div
                style={{ width: `${(summary.sent / summary.total_attempted) * 100}%` }}
                className="bg-blue-500 h-full"
                title={`Sent: ${summary.sent}`}
              />
              <div
                style={{ width: `${(summary.queued / summary.total_attempted) * 100}%` }}
                className="bg-amber-500 h-full"
                title={`Queued: ${summary.queued}`}
              />
              <div
                style={{ width: `${(summary.failed / summary.total_attempted) * 100}%` }}
                className="bg-rose-500 h-full"
                title={`Failed: ${summary.failed}`}
              />
            </>
          ) : (
            <div className="w-full bg-gray-200 dark:bg-charcoal-700 h-full" />
          )}
        </div>

        <div className="flex flex-wrap items-center gap-6 text-xs font-medium">
          <div className="flex items-center gap-2">
            <div className="w-3 h-3 rounded-full bg-emerald-500" />
            <span className="text-gray-700 dark:text-charcoal-200">Delivered ({summary.delivered})</span>
          </div>
          <div className="flex items-center gap-2">
            <div className="w-3 h-3 rounded-full bg-blue-500" />
            <span className="text-gray-700 dark:text-charcoal-200">Sent ({summary.sent})</span>
          </div>
          <div className="flex items-center gap-2">
            <div className="w-3 h-3 rounded-full bg-amber-500" />
            <span className="text-gray-700 dark:text-charcoal-200">Queued ({summary.queued})</span>
          </div>
          <div className="flex items-center gap-2">
            <div className="w-3 h-3 rounded-full bg-rose-500" />
            <span className="text-gray-700 dark:text-charcoal-200">Failed ({summary.failed})</span>
          </div>
          <div className="flex items-center gap-2">
            <div className="w-3 h-3 rounded-full bg-charcoal-500" />
            <span className="text-gray-700 dark:text-charcoal-200">Opted Out ({summary.opted_out ?? 0})</span>
          </div>
        </div>
      </div>

      {/* Tier, Daily Cap & Quality Health */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-3">
          <div className="flex items-center justify-between">
            <div>
              <h3 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
                Daily Unique Recipient Cap & Tier
              </h3>
              <p className="text-xs text-gray-500 dark:text-charcoal-300 mt-0.5 font-mono">
                Tier: {tierLimits.messaging_tier} (Africa/Tripoli reset)
              </p>
            </div>
            <span className={`inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full text-[11px] font-bold uppercase tracking-wider border ${qualityBadgeClass}`}>
              <Radio className="w-3 h-3" />
              <span>Quality: {tierLimits.quality_rating}</span>
            </span>
          </div>
          <div className="h-3 w-full bg-gray-100 dark:bg-charcoal-800 rounded-full overflow-hidden">
            <div
              style={{ width: `${capPct}%` }}
              className={`h-full transition-all ${capPct >= 90 ? 'bg-rose-500' : capPct >= 70 ? 'bg-amber-500' : 'bg-emerald-500'}`}
            />
          </div>
          <div className="flex items-center justify-between text-xs font-mono text-gray-500 dark:text-charcoal-300">
            <span>{tierLimits.used_today} unique recipients used today</span>
            <span>Cap: {tierLimits.daily_cap} ({capPct}%)</span>
          </div>
        </div>

        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-3">
          <div className="flex items-center justify-between">
            <h3 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
              Error Spike Alerts (&ge; 15% Failure Rate)
            </h3>
            <span className="text-xs font-mono text-gray-400">
              {recentAlerts.length} recent
            </span>
          </div>
          {recentAlerts.length === 0 ? (
            <p className="text-xs text-gray-500 dark:text-charcoal-300">
              No recent error-rate spike alerts recorded across active tenants.
            </p>
          ) : (
            <div className="space-y-2 max-h-36 overflow-y-auto">
              {recentAlerts.map((alert) => (
                <div
                  key={alert.id}
                  className="p-2.5 rounded-xl bg-rose-50 dark:bg-rose-950/30 border border-rose-200 dark:border-rose-900/50 text-xs flex items-center justify-between gap-2"
                >
                  <div className="flex items-center gap-2 text-rose-700 dark:text-rose-300">
                    <AlertTriangle className="w-3.5 h-3.5 shrink-0" />
                    <span className="font-semibold">{alert.tenant_schema}</span>
                    <span className="font-mono">
                      {alert.details?.error_rate_pct ?? '?'}% failed ({alert.details?.failed_count ?? 0}/{alert.details?.sample_size ?? 0})
                    </span>
                  </div>
                  <span className="text-[11px] font-mono text-gray-500 dark:text-charcoal-300 shrink-0">
                    {new Date(alert.created_at).toLocaleString()}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Per-Tenant Breakdown Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm overflow-x-auto">
        <div className="flex items-center justify-between mb-4">
          <h3 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
            Per-Tenant Messaging Health
          </h3>
          <span className="text-xs font-mono text-gray-400">
            {perTenant.length} tenants
          </span>
        </div>
        {perTenant.length === 0 ? (
          <p className="text-xs text-gray-500 dark:text-charcoal-300">
            No active provisioned tenants reporting telemetry yet.
          </p>
        ) : (
          <table className="w-full text-left text-xs">
            <thead>
              <tr className="border-b border-gray-200 dark:border-charcoal-700 text-gray-400 uppercase font-mono">
                <th className="py-2 pr-4">Tenant</th>
                <th className="py-2 pr-4">Tier</th>
                <th className="py-2 pr-4">Quality</th>
                <th className="py-2 pr-4">Today / Cap</th>
                <th className="py-2 pr-4">Delivered</th>
                <th className="py-2 pr-4">Failed</th>
                <th className="py-2">Opted Out</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-800">
              {perTenant.map((t) => (
                <tr key={t.schema_name} className="text-gray-700 dark:text-charcoal-200">
                  <td className="py-2.5 pr-4 font-medium">
                    <div>{t.name}</div>
                    <div className="text-[11px] text-gray-400 font-mono">{t.schema_name} • {t.provider}</div>
                  </td>
                  <td className="py-2.5 pr-4 font-mono">{t.messaging_tier}</td>
                  <td className="py-2.5 pr-4 font-mono">{t.quality_rating}</td>
                  <td className="py-2.5 pr-4 font-mono">{t.used_today} / {t.daily_cap}</td>
                  <td className="py-2.5 pr-4 font-mono text-emerald-600 dark:text-emerald-400">{t.delivered + t.read}</td>
                  <td className="py-2.5 pr-4 font-mono text-rose-600 dark:text-rose-400">{t.failed}</td>
                  <td className="py-2.5 font-mono">{t.opted_out}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </div>
  );
}

