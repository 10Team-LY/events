'use client';

import React, { useEffect, useState, useMemo } from 'react';
import {
  Users,
  Search,
  UserPlus,
  Trash2,
  RefreshCw,
  Filter,
  AlertCircle,
  Eye,
  X,
  CheckCircle2,
  AlertTriangle,
  PauseCircle,
  PlayCircle,
  ShieldAlert,
  Database,
  CreditCard,
  Building,
  RotateCcw
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { ClientTenant } from '@/lib/types';
import { formatDate } from '@/lib/utils';
import { CreateOrganizerModal } from '@/components/admin/CreateOrganizerModal';
import { DeleteOrganizerModal } from '@/components/admin/DeleteOrganizerModal';

export default function AdminOrganizersPage() {
  const [tenants, setTenants] = useState<ClientTenant[]>([]);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'active' | 'suspended' | 'ready' | 'pending' | 'failed'>('all');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  // Modals
  const [isCreateOpen, setIsCreateOpen] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<ClientTenant | null>(null);
  const [viewTarget, setViewTarget] = useState<ClientTenant | null>(null);
  const [cancellingSlug, setCancellingSlug] = useState<string | null>(null);
  const [activeTab, setActiveTab] = useState<'overview' | 'subscription' | 'database'>('overview');

  // Suspension confirmation
  const [suspendTarget, setSuspendTarget] = useState<ClientTenant | null>(null);
  const [isSuspending, setIsSuspending] = useState(false);

  const fetchTenants = async () => {
    try {
      setError(null);
      const res = await apiFetch<{ results: ClientTenant[] } | ClientTenant[]>('/public/tenants/');
      const list = Array.isArray(res) ? res : (res.results || []);
      setTenants(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch organizers list.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchTenants();
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchTenants();
  };

  const handleToggleSuspend = async (tenant: ClientTenant) => {
    try {
      setIsSuspending(true);
      setError(null);
      const newStatus = !tenant.is_active;
      await apiFetch(`/public/tenants/${tenant.slug}/`, {
        method: 'PATCH',
        body: JSON.stringify({ is_active: newStatus }),
      });
      setSuccessMsg(`Organizer ${tenant.name || tenant.schema_name} is now ${newStatus ? 'Active' : 'Suspended'}.`);
      setSuspendTarget(null);
      fetchTenants();
      setTimeout(() => setSuccessMsg(null), 4000);
    } catch (err: any) {
      setError(err.message || 'Failed to toggle organizer status.');
    } finally {
      setIsSuspending(false);
    }
  };

  const handleCancelDeletion = async (tenant: ClientTenant) => {
    try {
      setCancellingSlug(tenant.slug);
      await apiFetch(`/public/admin/tenants/${tenant.slug}/cancel-deletion/`, {
        method: 'POST',
      });
      setSuccessMsg(`Cancelled scheduled deletion for ${tenant.name || tenant.schema_name}.`);
      if (viewTarget?.slug === tenant.slug) {
        setViewTarget(null);
      }
      fetchTenants();
    } catch (err: any) {
      setError(err.message || 'Failed to cancel tenant deletion.');
    } finally {
      setCancellingSlug(null);
    }
  };

  // KPI Calculations
  const totalCount = tenants.length;
  const activeCount = tenants.filter(t => t.is_active).length;
  const suspendedCount = tenants.filter(t => !t.is_active).length;
  const failedCount = tenants.filter(t => t.provisioning_status === 'failed').length;

  // Filter and search
  const filteredTenants = useMemo(() => {
    return tenants.filter((t) => {
      const query = search.toLowerCase().trim();
      const matchesSearch =
        !query ||
        t.name?.toLowerCase().includes(query) ||
        t.schema_name?.toLowerCase().includes(query) ||
        t.contact_email?.toLowerCase().includes(query) ||
        t.contact_phone?.toLowerCase().includes(query) ||
        t.slug?.toLowerCase().includes(query);

      let matchesStatus = true;
      if (statusFilter === 'active') matchesStatus = t.is_active;
      else if (statusFilter === 'suspended') matchesStatus = !t.is_active;
      else if (statusFilter === 'ready') matchesStatus = t.provisioning_status === 'ready';
      else if (statusFilter === 'pending') matchesStatus = t.provisioning_status === 'pending';
      else if (statusFilter === 'failed') matchesStatus = t.provisioning_status === 'failed';

      return matchesSearch && matchesStatus;
    });
  }, [tenants, search, statusFilter]);

  return (
    <div className="space-y-6">
      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Organizers & Tenants Management
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Manage multi-tenant company schemas, soft account suspensions, and cascade deletions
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
          <button
            onClick={() => setIsCreateOpen(true)}
            className="flex items-center gap-2 px-4 py-2 rounded-xl bg-brand-600 hover:bg-brand-700 text-white text-xs font-semibold shadow-md shadow-brand-500/20 transition-all"
          >
            <UserPlus className="w-3.5 h-3.5" />
            <span>Provision Organizer</span>
          </button>
        </div>
      </div>

      {successMsg && (
        <div className="p-4 rounded-xl bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-900/60 text-xs text-emerald-700 dark:text-emerald-400 flex items-center gap-2">
          <CheckCircle2 className="w-4 h-4 shrink-0" />
          <span>{successMsg}</span>
        </div>
      )}

      {error && (
        <div className="p-4 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900/60 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
          <AlertCircle className="w-4 h-4 shrink-0" />
          <span>{error}</span>
        </div>
      )}

      {/* KPI Cards Strip */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-4">
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-gray-400 dark:text-charcoal-300">Total Organizers</span>
          <p className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 mt-1 font-mono">{totalCount}</p>
        </div>
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-emerald-600 dark:text-emerald-400">Active Tenants</span>
          <p className="text-2xl font-extrabold text-emerald-600 dark:text-emerald-400 mt-1 font-mono">{activeCount}</p>
        </div>
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-amber-600 dark:text-amber-400">Suspended Tenants</span>
          <p className="text-2xl font-extrabold text-amber-600 dark:text-amber-400 mt-1 font-mono">{suspendedCount}</p>
        </div>
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm">
          <span className="text-[11px] font-medium text-rose-600 dark:text-rose-400">Provisioning Failed</span>
          <p className="text-2xl font-extrabold text-rose-600 dark:text-rose-400 mt-1 font-mono">{failedCount}</p>
        </div>
      </div>

      {/* Search & Filter Bar */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex flex-col sm:flex-row items-center justify-between gap-4">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 dark:text-charcoal-300 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search by name, schema, email..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>

        <div className="flex items-center gap-2 w-full sm:w-auto">
          <Filter className="w-4 h-4 text-gray-400 shrink-0" />
          <div className="flex items-center gap-1 bg-gray-100 dark:bg-charcoal-800 p-1 rounded-xl text-xs font-medium">
            {(['all', 'active', 'suspended', 'ready', 'pending', 'failed'] as const).map((filter) => (
              <button
                key={filter}
                onClick={() => setStatusFilter(filter)}
                className={`px-3 py-1 rounded-lg capitalize transition-colors ${statusFilter === filter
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

      {/* Main Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Organizer</th>
                <th className="py-3 px-6">Schema & Slug</th>
                <th className="py-3 px-6">Contact Details</th>
                <th className="py-3 px-6">Provisioning</th>
                <th className="py-3 px-6">Account Status</th>
                <th className="py-3 px-6">Created On</th>
                <th className="py-3 px-6 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {filteredTenants.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400 dark:text-charcoal-300">
                    {search || statusFilter !== 'all'
                      ? 'No organizers match the selected filters.'
                      : 'No organizers provisioned yet. Click "Provision Organizer" to create one.'}
                  </td>
                </tr>
              ) : (
                filteredTenants.map((t) => (
                  <tr key={t.id} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    {/* Organizer Name */}
                    <td className="py-4 px-6">
                      <div className="flex items-center gap-3">
                        <div className="w-8 h-8 rounded-full bg-brand-50 dark:bg-brand-900/40 text-brand-700 dark:text-brand-300 font-bold text-xs flex items-center justify-center shrink-0">
                          {t.name ? t.name.slice(0, 1).toUpperCase() : 'O'}
                        </div>
                        <div className="flex flex-col">
                          <span className="font-semibold text-gray-900 dark:text-charcoal-100">
                            {t.name || 'Unnamed Organizer'}
                          </span>
                          <span className="text-[11px] text-gray-400">
                            ID: #{t.id}
                          </span>
                        </div>
                      </div>
                    </td>

                    {/* Schema & Slug */}
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <code className="text-xs font-mono font-semibold text-brand-600 dark:text-brand-400">
                          {t.schema_name}
                        </code>
                        <span className="text-[10px] text-gray-400 font-mono truncate max-w-[140px]" title={t.slug}>
                          {t.slug}
                        </span>
                      </div>
                    </td>

                    {/* Contact */}
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="text-gray-900 dark:text-charcoal-100">
                          {t.contact_email || '—'}
                        </span>
                        {t.contact_phone && (
                          <span className="text-[11px] text-gray-400 font-mono">
                            {t.contact_phone}
                          </span>
                        )}
                      </div>
                    </td>

                    {/* Provisioning */}
                    <td className="py-4 px-6">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${t.provisioning_status === 'ready'
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50'
                            : t.provisioning_status === 'failed'
                              ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border border-rose-200/50'
                              : 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 border border-amber-200/50'
                          }`}
                      >
                        {t.provisioning_status}
                      </span>
                    </td>

                    {/* Status / Active */}
                    <td className="py-4 px-6">
                      <span
                        className={`inline-flex items-center px-2 py-0.5 rounded-full text-[10px] font-semibold ${t.is_active
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400'
                            : 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400'
                          }`}
                      >
                        {t.is_active ? 'Active' : 'Suspended'}
                      </span>
                      {t.on_trial && (
                        <span className="ml-1.5 text-[10px] px-1.5 py-0.5 rounded bg-blue-50 dark:bg-blue-950/40 text-blue-600 dark:text-blue-400 font-medium">
                          Trial
                        </span>
                      )}
                      {(t.deletion_requested_at || t.latest_deletion_request?.status === 'pending') && t.latest_deletion_request?.status !== 'failed' && (
                        <span className="ml-1.5 inline-flex items-center gap-1 text-[10px] px-1.5 py-0.5 rounded bg-rose-50 dark:bg-rose-950/40 text-rose-700 dark:text-rose-300 font-semibold border border-rose-200 dark:border-rose-900">
                          Deletion pending{t.deletion_scheduled_for ? ` · ${formatDate(t.deletion_scheduled_for)}` : ''}
                        </span>
                      )}
                      {t.latest_deletion_request?.status === 'failed' && (
                        <span
                          title={t.latest_deletion_request.error || 'Deletion job failed'}
                          className="ml-1.5 inline-flex items-center gap-1 text-[10px] px-1.5 py-0.5 rounded bg-red-100 dark:bg-red-950/60 text-red-800 dark:text-red-300 font-semibold border border-red-300 dark:border-red-800"
                        >
                          Deletion failed
                        </span>
                      )}
                    </td>

                    {/* Created */}
                    <td className="py-4 px-6 text-gray-500 dark:text-charcoal-300">
                      {formatDate(t.created_on)}
                    </td>

                    {/* Actions */}
                    <td className="py-4 px-6 text-right">
                      <div className="flex items-center justify-end gap-1.5">
                        {/* View Details */}
                        <button
                          onClick={() => {
                            setViewTarget(t);
                            setActiveTab('overview');
                          }}
                          title="View Details"
                          className="p-1.5 rounded-lg text-gray-500 hover:text-gray-900 dark:text-charcoal-300 dark:hover:text-charcoal-100 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
                        >
                          <Eye className="w-4 h-4" />
                        </button>

                        {/* Soft Suspend / Reactivate */}
                        <button
                          onClick={() => setSuspendTarget(t)}
                          title={t.is_active ? "Soft Suspend Organizer" : "Reactivate Organizer"}
                          className={`p-1.5 rounded-lg transition-colors ${t.is_active
                              ? 'text-amber-500 hover:bg-amber-50 dark:hover:bg-amber-950/40'
                              : 'text-emerald-500 hover:bg-emerald-50 dark:hover:bg-emerald-950/40'
                            }`}
                        >
                          {t.is_active ? <PauseCircle className="w-4 h-4" /> : <PlayCircle className="w-4 h-4" />}
                        </button>

                        {/* Cancel Deletion Button when pending/failed */}
                        {(t.deletion_requested_at || t.latest_deletion_request?.status === 'pending' || t.latest_deletion_request?.status === 'failed') && (
                          <button
                            onClick={() => handleCancelDeletion(t)}
                            disabled={cancellingSlug === t.slug}
                            title="Cancel Deletion"
                            className="p-1.5 rounded-lg text-emerald-600 hover:bg-emerald-50 dark:text-emerald-400 dark:hover:bg-emerald-950/40 transition-colors disabled:opacity-50"
                          >
                            <RotateCcw className="w-4 h-4" />
                          </button>
                        )}

                        {/* Cascade Delete / Delete Now Button */}
                        <button
                          onClick={() => setDeleteTarget(t)}
                          title={(t.deletion_requested_at || t.latest_deletion_request?.status === 'pending' || t.latest_deletion_request?.status === 'failed') ? "Delete Now & Drop PostgreSQL Schema" : "Delete Organizer & Drop PostgreSQL Schema"}
                          className="p-1.5 rounded-lg text-rose-500 hover:text-rose-700 dark:text-rose-400 dark:hover:text-rose-300 hover:bg-rose-50 dark:hover:bg-rose-950/40 transition-colors"
                        >
                          <Trash2 className="w-4 h-4" />
                        </button>
                      </div>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Details Tabbed Drawer / Modal */}
      {viewTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-xl bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 sm:p-8 space-y-6">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <div>
                <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  Organizer Management & Inspection
                </h3>
                <p className="text-xs text-gray-500 mt-0.5">
                  Tenant schema: <span className="font-mono font-bold text-brand-600 dark:text-brand-400">{viewTarget.schema_name}</span>
                </p>
              </div>
              <button
                onClick={() => setViewTarget(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            {/* Tab navigation */}
            <div className="flex items-center gap-2 border-b border-gray-100 dark:border-charcoal-700 pb-2">
              <button
                onClick={() => setActiveTab('overview')}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition-colors flex items-center gap-1.5 ${activeTab === 'overview'
                    ? 'bg-brand-50 text-brand-700 dark:bg-brand-900/30 dark:text-brand-300'
                    : 'text-gray-500 hover:text-gray-900 dark:hover:text-charcoal-100'
                  }`}
              >
                <Building className="w-3.5 h-3.5" />
                <span>Overview</span>
              </button>
              <button
                onClick={() => setActiveTab('subscription')}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition-colors flex items-center gap-1.5 ${activeTab === 'subscription'
                    ? 'bg-brand-50 text-brand-700 dark:bg-brand-900/30 dark:text-brand-300'
                    : 'text-gray-500 hover:text-gray-900 dark:hover:text-charcoal-100'
                  }`}
              >
                <CreditCard className="w-3.5 h-3.5" />
                <span>Subscription</span>
              </button>
              <button
                onClick={() => setActiveTab('database')}
                className={`px-3 py-1.5 rounded-xl text-xs font-semibold transition-colors flex items-center gap-1.5 ${activeTab === 'database'
                    ? 'bg-brand-50 text-brand-700 dark:bg-brand-900/30 dark:text-brand-300'
                    : 'text-gray-500 hover:text-gray-900 dark:hover:text-charcoal-100'
                  }`}
              >
                <Database className="w-3.5 h-3.5" />
                <span>Database & Security</span>
              </button>
            </div>

            {/* Tab Content */}
            <div className="text-xs space-y-4 min-h-[180px]">
              {activeTab === 'overview' && (
                <div className="space-y-4">
                  <div className="grid grid-cols-2 gap-4">
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Organizer Name</span>
                      <p className="text-sm font-bold text-gray-900 dark:text-charcoal-100 mt-1">
                        {viewTarget.name || 'Unnamed'}
                      </p>
                    </div>
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Provisioning Status</span>
                      <p className="text-sm font-bold capitalize mt-1 text-emerald-600 dark:text-emerald-400">
                        {viewTarget.provisioning_status}
                      </p>
                    </div>
                  </div>

                  <div className="grid grid-cols-2 gap-4">
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Contact Email</span>
                      <p className="text-xs text-gray-900 dark:text-charcoal-100 mt-1">{viewTarget.contact_email || '—'}</p>
                    </div>
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Contact Phone</span>
                      <p className="text-xs text-gray-900 dark:text-charcoal-100 mt-1 font-mono">{viewTarget.contact_phone || '—'}</p>
                    </div>
                  </div>
                </div>
              )}

              {activeTab === 'subscription' && (
                <div className="space-y-4">
                  <div className="grid grid-cols-2 gap-4">
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Account Status</span>
                      <p className="text-sm font-bold mt-1 text-gray-900 dark:text-charcoal-100">
                        {viewTarget.is_active ? 'Active' : 'Suspended'}
                      </p>
                    </div>
                    <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                      <span className="text-gray-400 font-medium">Trial Account</span>
                      <p className="text-sm font-bold text-blue-600 dark:text-blue-400 mt-1">
                        {viewTarget.on_trial ? 'Yes (Trial Active)' : 'No (Commercial)'}
                      </p>
                    </div>
                  </div>

                  <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                    <span className="text-gray-400 font-medium">Subscription Validity Expiration</span>
                    <p className="text-xs font-mono text-gray-900 dark:text-charcoal-100 mt-1">
                      {viewTarget.paid_until ? formatDate(viewTarget.paid_until) : 'Lifetime / Unlimited'}
                    </p>
                  </div>

                  {(viewTarget.deletion_requested_at || viewTarget.latest_deletion_request?.status === 'pending' || viewTarget.latest_deletion_request?.status === 'failed') && (
                    <div className="p-3 rounded-xl bg-rose-50 dark:bg-rose-950/30 border border-rose-200 dark:border-rose-900 space-y-1">
                      <div className="flex items-center gap-2 text-rose-700 dark:text-rose-300 font-semibold text-xs">
                        <AlertTriangle className="w-4 h-4" />
                        <span>
                          {viewTarget.latest_deletion_request?.status === 'failed'
                            ? 'Account deletion job failed'
                            : 'Account deletion pending'}
                        </span>
                      </div>
                      {viewTarget.deletion_scheduled_for && (
                        <p className="text-xs text-rose-600 dark:text-rose-400 font-mono">
                          Scheduled for: {formatDate(viewTarget.deletion_scheduled_for)}
                        </p>
                      )}
                      {viewTarget.latest_deletion_request?.error && (
                        <p className="text-xs text-red-700 dark:text-red-300 font-mono break-all">
                          Step `{viewTarget.latest_deletion_request.last_step || 'unknown'}` ({viewTarget.latest_deletion_request.attempts} attempts): {viewTarget.latest_deletion_request.error}
                        </p>
                      )}
                    </div>
                  )}
                </div>
              )}

              {activeTab === 'database' && (
                <div className="space-y-4">
                  <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                    <span className="text-gray-400 font-medium">PostgreSQL Isolated Schema</span>
                    <p className="text-sm font-mono font-bold text-brand-600 dark:text-brand-400 mt-1">
                      {viewTarget.schema_name}
                    </p>
                  </div>

                  <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                    <span className="text-gray-400 font-medium">Tenant UUID Slug</span>
                    <p className="text-xs font-mono text-gray-700 dark:text-charcoal-200 mt-1 select-all break-all">
                      {viewTarget.slug}
                    </p>
                  </div>
                </div>
              )}
            </div>

            {/* Bottom Actions */}
            <div className="flex items-center justify-between pt-4 border-t border-gray-100 dark:border-charcoal-700">
              {(viewTarget.deletion_requested_at || viewTarget.latest_deletion_request?.status === 'pending' || viewTarget.latest_deletion_request?.status === 'failed') && (
                <button
                  type="button"
                  disabled={cancellingSlug === viewTarget.slug}
                  onClick={() => handleCancelDeletion(viewTarget)}
                  className="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold text-emerald-700 dark:text-emerald-300 hover:bg-emerald-50 dark:hover:bg-emerald-950/40 transition-colors disabled:opacity-50"
                >
                  <RotateCcw className="w-3.5 h-3.5" />
                  <span>{cancellingSlug === viewTarget.slug ? 'Cancelling...' : 'Cancel deletion'}</span>
                </button>
              )}
              <button
                type="button"
                onClick={() => {
                  const target = viewTarget;
                  setViewTarget(null);
                  setDeleteTarget(target);
                }}
                className="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 transition-colors"
              >
                <Trash2 className="w-3.5 h-3.5" />
                <span>
                  {(viewTarget.deletion_requested_at || viewTarget.latest_deletion_request?.status === 'pending' || viewTarget.latest_deletion_request?.status === 'failed')
                    ? 'Delete now'
                    : 'Cascade Delete'}
                </span>
              </button>
              <button
                type="button"
                onClick={() => setViewTarget(null)}
                className="px-4 py-2 rounded-xl bg-gray-900 dark:bg-charcoal-700 hover:bg-black text-white text-xs font-semibold transition-colors"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Suspend / Reactivate Confirmation Modal */}
      {suspendTarget && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-md bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-4">
            <div className="flex items-center gap-3 pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <div className={`p-2.5 rounded-xl ${suspendTarget.is_active ? 'bg-amber-50 text-amber-600' : 'bg-emerald-50 text-emerald-600'}`}>
                {suspendTarget.is_active ? <PauseCircle className="w-5 h-5" /> : <PlayCircle className="w-5 h-5" />}
              </div>
              <div>
                <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  {suspendTarget.is_active ? 'Suspend Organizer Access' : 'Reactivate Organizer Access'}
                </h3>
                <p className="text-xs text-gray-500 mt-0.5">
                  Tenant: {suspendTarget.name || suspendTarget.schema_name}
                </p>
              </div>
            </div>

            <p className="text-xs text-gray-600 dark:text-charcoal-200 leading-relaxed">
              {suspendTarget.is_active
                ? 'Suspending this organizer will temporarily block all organizer and staff logins for this tenant. The PostgreSQL database schema and data remain 100% intact and can be resumed at any time.'
                : 'Reactivating will immediately restore full portal access and mobile ticket scanning for this organizer and their assigned staff.'}
            </p>

            <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setSuspendTarget(null)}
                className="px-4 py-2 rounded-xl bg-gray-100 dark:bg-charcoal-800 text-gray-700 dark:text-charcoal-200 text-xs font-semibold"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={isSuspending}
                onClick={() => handleToggleSuspend(suspendTarget)}
                className={`px-4 py-2 rounded-xl text-white text-xs font-bold transition-all disabled:opacity-50 ${suspendTarget.is_active
                    ? 'bg-amber-600 hover:bg-amber-700'
                    : 'bg-emerald-600 hover:bg-emerald-700'
                  }`}
              >
                {isSuspending ? 'Updating...' : suspendTarget.is_active ? 'Suspend Account' : 'Reactivate Account'}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Create Modal */}
      <CreateOrganizerModal
        isOpen={isCreateOpen}
        onClose={() => setIsCreateOpen(false)}
        onCreated={fetchTenants}
      />

      {/* Cascade Delete Confirmation Modal */}
      <DeleteOrganizerModal
        tenant={deleteTarget}
        isOpen={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        onDeleted={fetchTenants}
      />
    </div>
  );
}
