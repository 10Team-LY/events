'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import {
  Users,
  CheckCircle2,
  Clock,
  Calendar,
  Ticket,
  QrCode,
  CreditCard,
  Receipt,
  DollarSign,
  Activity,
  UserPlus,
  RefreshCw,
  ChevronRight,
  AlertCircle,
  Layers,
  Cpu,
  ShieldCheck,
  Filter
} from 'lucide-react';
import { MetricCard } from '@/components/admin/MetricCard';
import { CreateOrganizerModal } from '@/components/admin/CreateOrganizerModal';
import { apiFetch } from '@/lib/api';
import { DashboardOverviewData, ClientTenant } from '@/lib/types';
import { formatDate } from '@/lib/utils';

export default function AdminDashboardPage() {
  const [data, setData] = useState<DashboardOverviewData | null>(null);
  const [dateRange, setDateRange] = useState('30d');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const fetchData = async (range = dateRange) => {
    try {
      setError(null);
      const res = await apiFetch<DashboardOverviewData>(`/public/admin/dashboard/overview/?range=${range}`);
      setData(res);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch platform metrics.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchData(dateRange);
  }, [dateRange]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchData(dateRange);
  };

  const kpis = data?.kpis;

  return (
    <div className="space-y-8">
      {/* Top Welcome & Actions */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Platform Operations Center
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Real-time multi-tenant telemetry, subscriber registry, and event operations
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-3">
          {/* Date range filter */}
          <div className="flex items-center gap-1 bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 p-1 rounded-xl shadow-xs text-xs">
            <Filter className="w-3.5 h-3.5 text-gray-400 ml-2 mr-1" />
            {[
              { id: 'today', label: 'Today' },
              { id: '7d', label: '7D' },
              { id: '30d', label: '30D' },
              { id: '90d', label: '90D' },
              { id: 'all', label: 'All' },
            ].map((r) => (
              <button
                key={r.id}
                onClick={() => setDateRange(r.id)}
                className={`px-2.5 py-1 rounded-lg font-medium transition-colors ${dateRange === r.id
                    ? 'bg-brand-600 text-white font-bold shadow-xs'
                    : 'text-gray-600 dark:text-charcoal-200 hover:text-gray-900 dark:hover:text-charcoal-100'
                  }`}
              >
                {r.label}
              </button>
            ))}
          </div>

          <button
            onClick={handleRefresh}
            disabled={isRefreshing}
            className="flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 text-xs font-semibold text-gray-700 dark:text-charcoal-200 hover:bg-gray-50 dark:hover:bg-charcoal-800 transition-colors shadow-xs disabled:opacity-50"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${isRefreshing ? 'animate-spin' : ''}`} />
            <span>Refresh</span>
          </button>

          <button
            onClick={() => setIsCreateOpen(true)}
            className="flex items-center gap-2 px-4 py-2 rounded-xl bg-brand-600 hover:bg-brand-700 text-white text-xs font-semibold shadow-md shadow-brand-500/20 transition-all"
          >
            <UserPlus className="w-3.5 h-3.5" />
            <span>Provision Organizer</span>
          </button>
        </div>
      </div>

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* Primary KPI Grid (12 Cards grouped logically) */}
      <div className="space-y-4">
        {/* Row 1: Tenants & Subscriptions */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <MetricCard
            title="Total Organizers"
            value={isLoading ? '...' : (kpis?.total_organizers ?? 0)}
            subtitle={`${kpis?.active_organizers ?? 0} active • ${kpis?.suspended_organizers ?? 0} suspended`}
            icon={Users}
            color="brand"
          />
          <MetricCard
            title="Active Subscriptions"
            value={isLoading ? '...' : (kpis?.active_subscriptions ?? 0)}
            subtitle={`${kpis?.on_trial_organizers ?? 0} on trial`}
            icon={CreditCard}
            color="emerald"
          />
          <MetricCard
            title="Pending Payments"
            value={isLoading ? '...' : (kpis?.pending_payments ?? 0)}
            subtitle="Manual bank receipts awaiting review"
            icon={Receipt}
            color="amber"
          />
          <MetricCard
            title="Monthly Revenue (Est)"
            value={isLoading ? '...' : `$${kpis?.monthly_revenue?.toLocaleString() ?? 0}`}
            subtitle="Normalized subscription value"
            icon={DollarSign}
            color="blue"
          />
        </div>

        {/* Row 2: Event & Guest Operations Cross-Tenant */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <MetricCard
            title="Total Events"
            value={isLoading ? '...' : (kpis?.total_events ?? 0)}
            subtitle={`${kpis?.active_events ?? 0} live now`}
            icon={Calendar}
            color="brand"
          />
          <MetricCard
            title="Total Guests"
            value={isLoading ? '...' : (kpis?.total_guests ?? 0)}
            subtitle="Platform-wide guest records"
            icon={Ticket}
            color="blue"
          />
          <MetricCard
            title="Confirmed RSVPs"
            value={isLoading ? '...' : (kpis?.confirmed_rsvps ?? 0)}
            subtitle="Responded affirmatively"
            icon={CheckCircle2}
            color="emerald"
          />
          <MetricCard
            title="Total Gate Check-ins"
            value={isLoading ? '...' : (kpis?.total_checkins ?? 0)}
            subtitle="QR tokens scanned at gates"
            icon={QrCode}
            color="emerald"
          />
        </div>
      </div>

      {/* Infrastructure Telemetry Quick Strip */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-xs">
        <div className="flex items-center justify-between pb-4 border-b border-gray-100 dark:border-charcoal-700 mb-5">
          <div className="flex items-center gap-2.5">
            <Activity className="w-5 h-5 text-brand-600 dark:text-brand-400" />
            <h2 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
              Live Infrastructure Telemetry
            </h2>
          </div>
          <Link
            href="/system-status"
            className="text-xs font-semibold text-brand-600 dark:text-brand-400 hover:underline flex items-center gap-1"
          >
            <span>Full System Details</span>
            <ChevronRight className="w-3.5 h-3.5" />
          </Link>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
          <Link
            href="/system-status"
            className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 hover:border-brand-500/40 transition-colors group"
          >
            <div className="flex items-center justify-between">
              <span className="text-xs text-gray-500 dark:text-charcoal-300 font-medium">PostgreSQL 16 Engine</span>
              <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
            </div>
            <p className="text-lg font-extrabold text-gray-900 dark:text-charcoal-100 mt-2 font-mono">
              Schema Isolation
            </p>
            <p className="text-[11px] text-gray-500 dark:text-charcoal-300 mt-1">
              Multi-tenant connection healthy
            </p>
          </Link>

          <Link
            href="/operations/rabbitmq"
            className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 hover:border-brand-500/40 transition-colors group"
          >
            <div className="flex items-center justify-between">
              <span className="text-xs text-gray-500 dark:text-charcoal-300 font-medium">RabbitMQ Message Broker</span>
              <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
            </div>
            <p className="text-lg font-extrabold text-gray-900 dark:text-charcoal-100 mt-2 font-mono">
              AMQP 3.13 Active
            </p>
            <p className="text-[11px] text-gray-500 dark:text-charcoal-300 mt-1">
              Click to view live queue depths
            </p>
          </Link>

          <Link
            href="/operations/celery"
            className="p-4 rounded-xl bg-gray-50 dark:bg-charcoal-800/50 border border-gray-100 dark:border-charcoal-700 hover:border-brand-500/40 transition-colors group"
          >
            <div className="flex items-center justify-between">
              <span className="text-xs text-gray-500 dark:text-charcoal-300 font-medium">Celery Task Workers</span>
              <span className="w-2.5 h-2.5 rounded-full bg-emerald-500" />
            </div>
            <p className="text-lg font-extrabold text-gray-900 dark:text-charcoal-100 mt-2 font-mono">
              Prefork Concurrency (16)
            </p>
            <p className="text-[11px] text-gray-500 dark:text-charcoal-300 mt-1">
              Click to inspect background worker tasks
            </p>
          </Link>
        </div>
      </div>

      {/* 2-Column: Recent Organizers & Recent Audit Feed */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Recent Organizers */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-xs overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-100 dark:border-charcoal-700 flex items-center justify-between">
            <h2 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
              Recent Organizers
            </h2>
            <Link
              href="/organizers"
              className="text-xs font-semibold text-brand-600 dark:text-brand-400 hover:underline flex items-center gap-1"
            >
              <span>View All</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs">
            {!data?.recent_organizers?.length ? (
              <div className="p-8 text-center text-gray-400">No organizers yet.</div>
            ) : (
              data.recent_organizers.map((org) => (
                <div key={org.id} className="p-4 flex items-center justify-between hover:bg-gray-50/50 dark:hover:bg-charcoal-800/30 transition-colors">
                  <div>
                    <span className="font-semibold text-gray-900 dark:text-charcoal-100 block">
                      {org.name}
                    </span>
                    <span className="text-[11px] text-gray-400 font-mono">
                      {org.schema_name} • {org.email || 'No email'}
                    </span>
                  </div>
                  <div className="flex items-center gap-2">
                    <span
                      className={`px-2 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${org.status === 'active'
                          ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400'
                          : 'bg-gray-100 text-gray-500'
                        }`}
                    >
                      {org.status}
                    </span>
                    <span className="text-gray-400 text-[11px]">
                      {formatDate(org.created_on)}
                    </span>
                  </div>
                </div>
              ))
            )}
          </div>
        </div>

        {/* Audit Activity Feed */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-xs overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-100 dark:border-charcoal-700 flex items-center justify-between">
            <h2 className="text-sm font-bold text-gray-900 dark:text-charcoal-100">
              Recent Administrative Actions
            </h2>
            <Link
              href="/security/audit-logs"
              className="text-xs font-semibold text-brand-600 dark:text-brand-400 hover:underline flex items-center gap-1"
            >
              <span>Full Audit Trail</span>
              <ChevronRight className="w-3.5 h-3.5" />
            </Link>
          </div>

          <div className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs">
            {!data?.activity_feed?.length ? (
              <div className="p-8 text-center text-gray-400">
                No administrative actions recorded in the selected period.
              </div>
            ) : (
              data.activity_feed.map((act) => (
                <div key={act.id} className="p-4 flex items-center justify-between hover:bg-gray-50/50 dark:hover:bg-charcoal-800/30 transition-colors">
                  <div className="flex items-center gap-3">
                    <div className="p-2 rounded-lg bg-gray-100 dark:bg-charcoal-800 text-gray-600 dark:text-charcoal-300">
                      <ShieldCheck className="w-4 h-4 text-brand-600 dark:text-brand-400" />
                    </div>
                    <div>
                      <span className="font-semibold text-gray-900 dark:text-charcoal-100 block">
                        {act.action}
                      </span>
                      <span className="text-[11px] text-gray-400">
                        Admin: <strong className="text-gray-700 dark:text-charcoal-200">{act.admin}</strong> • Target: {act.target_type}:{act.target_id}
                      </span>
                    </div>
                  </div>
                  <span className="text-[10px] text-gray-400">
                    {new Date(act.timestamp).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}
                  </span>
                </div>
              ))
            )}
          </div>
        </div>
      </div>

      {/* Modal for Provisioning */}
      <CreateOrganizerModal
        isOpen={isCreateOpen}
        onClose={() => setIsCreateOpen(false)}
        onCreated={() => fetchData(dateRange)}
      />
    </div>
  );
}
