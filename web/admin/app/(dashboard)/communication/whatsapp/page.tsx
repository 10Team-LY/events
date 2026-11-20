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
    failed: 0,
    total_attempted: 0,
    success_rate: 100,
  };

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
        </div>
      </div>
    </div>
  );
}

