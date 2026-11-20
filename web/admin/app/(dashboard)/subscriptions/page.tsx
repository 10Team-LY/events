'use client';

import React, { useEffect, useState } from 'react';
import { 
  CreditCard, 
  Search, 
  RefreshCw, 
  Calendar, 
  CheckCircle2, 
  AlertCircle, 
  Clock, 
  Sparkles,
  SlidersHorizontal,
  X
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { TenantSubscriptionItem, SubscriptionPlanItem } from '@/lib/types';
import { formatDate } from '@/lib/utils';

export default function AdminSubscriptionsPage() {
  const [subscriptions, setSubscriptions] = useState<TenantSubscriptionItem[]>([]);
  const [plans, setPlans] = useState<SubscriptionPlanItem[]>([]);
  const [search, setSearch] = useState('');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  // Modal State for Subscription Adjustment
  const [selectedTenant, setSelectedTenant] = useState<TenantSubscriptionItem | null>(null);
  const [selectedPlanId, setSelectedPlanId] = useState<number | ''>('');
  const [extendDays, setExtendDays] = useState<number>(30);
  const [isSubmitting, setIsSubmitting] = useState(false);

  const fetchSubscriptions = async () => {
    try {
      setError(null);
      const res = await apiFetch<{ results: TenantSubscriptionItem[]; plans: SubscriptionPlanItem[] }>('/public/admin/subscriptions/');
      setSubscriptions(res.results || []);
      setPlans(res.plans || []);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch subscription records.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchSubscriptions();
  }, []);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchSubscriptions();
  };

  const handleUpdateSubscription = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!selectedTenant) return;

    try {
      setIsSubmitting(true);
      setError(null);
      await apiFetch('/public/admin/subscriptions/', {
        method: 'PATCH',
        body: JSON.stringify({
          tenant_slug: selectedTenant.slug,
          plan_id: selectedPlanId ? Number(selectedPlanId) : undefined,
          extend_days: extendDays > 0 ? extendDays : undefined,
        }),
      });

      setSuccessMsg(`Successfully updated subscription for ${selectedTenant.organizer_name}.`);
      setSelectedTenant(null);
      fetchSubscriptions();
      setTimeout(() => setSuccessMsg(null), 4000);
    } catch (err: any) {
      setError(err.message || 'Failed to update subscription.');
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleToggleActive = async (tenant: TenantSubscriptionItem) => {
    try {
      setError(null);
      await apiFetch('/public/admin/subscriptions/', {
        method: 'PATCH',
        body: JSON.stringify({
          tenant_slug: tenant.slug,
          is_active: !tenant.is_active,
        }),
      });
      fetchSubscriptions();
    } catch (err: any) {
      setError(err.message || 'Failed to toggle account activation.');
    }
  };

  const filtered = subscriptions.filter((s) => {
    const q = search.toLowerCase().trim();
    return !q || s.organizer_name?.toLowerCase().includes(q) || s.schema_name?.toLowerCase().includes(q);
  });

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Tenant Subscriptions & Plans
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Manage organizer subscription tiers, extend expiration dates, and activate or suspend accounts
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

      {/* Available Plans Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        {plans.map((p) => (
          <div
            key={p.id}
            className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-5 shadow-sm space-y-3 relative overflow-hidden"
          >
            <div className="flex items-center justify-between">
              <span className="text-xs font-bold uppercase tracking-wider text-brand-600 dark:text-brand-400">
                {p.billing_cycle}
              </span>
              <span className="text-xs font-mono font-bold text-gray-900 dark:text-charcoal-100">
                SAR {p.price}
              </span>
            </div>
            <div>
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">{p.name}</h3>
              <p className="text-xs text-gray-500 dark:text-charcoal-300 mt-0.5">{p.description}</p>
            </div>
            <div className="pt-2 border-t border-gray-100 dark:border-charcoal-700 text-[11px] text-gray-500 dark:text-charcoal-300 flex justify-between">
              <span>Max Events: {p.max_events}</span>
              <span>Guests/Event: {p.max_guests_per_event}</span>
            </div>
          </div>
        ))}
      </div>

      {/* Search */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-4 shadow-sm flex items-center justify-between">
        <div className="relative w-full sm:w-80">
          <Search className="w-4 h-4 text-gray-400 absolute left-3.5 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Search organizer or schema..."
            className="w-full pl-9 pr-4 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30 focus:border-brand-500 transition-all"
          />
        </div>
      </div>

      {/* Subscriptions Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Organizer</th>
                <th className="py-3 px-6">Current Plan</th>
                <th className="py-3 px-6">Paid Until</th>
                <th className="py-3 px-6">Trial</th>
                <th className="py-3 px-6">Status</th>
                <th className="py-3 px-6 text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={6} className="py-12 text-center text-gray-400">
                    Loading subscription records...
                  </td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={6} className="py-12 text-center text-gray-400">
                    No subscriptions found.
                  </td>
                </tr>
              ) : (
                filtered.map((sub) => (
                  <tr key={sub.slug} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-bold text-gray-900 dark:text-charcoal-100">{sub.organizer_name}</span>
                        <code className="text-[10px] font-mono text-brand-600 dark:text-brand-400">{sub.schema_name}</code>
                      </div>
                    </td>

                    <td className="py-4 px-6">
                      <span className="inline-flex items-center px-2.5 py-1 rounded-lg text-xs font-semibold bg-brand-50 dark:bg-brand-900/30 text-brand-700 dark:text-brand-300">
                        {sub.plan_name}
                      </span>
                    </td>

                    <td className="py-4 px-6 font-mono text-gray-700 dark:text-charcoal-200">
                      {sub.paid_until ? formatDate(sub.paid_until) : 'Lifetime / Unset'}
                    </td>

                    <td className="py-4 px-6">
                      {sub.on_trial ? (
                        <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-blue-50 dark:bg-blue-950/40 text-blue-600 dark:text-blue-400">
                          Trial
                        </span>
                      ) : (
                        <span className="text-[10px] text-gray-400">Paid</span>
                      )}
                    </td>

                    <td className="py-4 px-6">
                      <button
                        onClick={() => handleToggleActive(sub)}
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[10px] font-semibold transition-colors ${
                          sub.is_active
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 hover:bg-emerald-100'
                            : 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 hover:bg-rose-100'
                        }`}
                      >
                        {sub.is_active ? 'Active' : 'Suspended'}
                      </button>
                    </td>

                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => {
                          setSelectedTenant(sub);
                          setExtendDays(30);
                        }}
                        className="px-3 py-1.5 rounded-xl bg-gray-100 dark:bg-charcoal-800 hover:bg-gray-200 dark:hover:bg-charcoal-700 text-gray-900 dark:text-charcoal-100 text-xs font-semibold transition-colors"
                      >
                        Adjust / Extend
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Adjust Modal */}
      {selectedTenant && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-md bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-5">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Adjust Subscription
              </h3>
              <button
                onClick={() => setSelectedTenant(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleUpdateSubscription} className="space-y-4 text-xs">
              <div>
                <label className="block text-gray-400 font-medium mb-1">Organizer</label>
                <p className="font-bold text-sm text-gray-900 dark:text-charcoal-100">{selectedTenant.organizer_name}</p>
              </div>

              <div>
                <label className="block text-gray-700 dark:text-charcoal-200 font-medium mb-1">
                  Assign Plan
                </label>
                <select
                  value={selectedPlanId}
                  onChange={(e) => setSelectedPlanId(e.target.value ? Number(e.target.value) : '')}
                  className="w-full px-3 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30"
                >
                  <option value="">Keep current plan ({selectedTenant.plan_name})</option>
                  {plans.map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.name} ({p.billing_cycle}) - SAR {p.price}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-gray-700 dark:text-charcoal-200 font-medium mb-1">
                  Extend Validity (Days)
                </label>
                <div className="flex items-center gap-2">
                  {[7, 30, 90, 365].map((d) => (
                    <button
                      key={d}
                      type="button"
                      onClick={() => setExtendDays(d)}
                      className={`px-3 py-1.5 rounded-xl border text-xs font-semibold ${
                        extendDays === d
                          ? 'bg-brand-600 text-white border-brand-600'
                          : 'bg-gray-50 dark:bg-charcoal-800 border-gray-200 dark:border-charcoal-700 text-gray-700 dark:text-charcoal-200'
                      }`}
                    >
                      +{d}d
                    </button>
                  ))}
                </div>
              </div>

              <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setSelectedTenant(null)}
                  className="px-4 py-2 rounded-xl bg-gray-100 dark:bg-charcoal-800 text-gray-700 dark:text-charcoal-200 font-semibold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={isSubmitting}
                  className="px-4 py-2 rounded-xl bg-brand-600 hover:bg-brand-700 text-white font-semibold shadow-md shadow-brand-500/20 disabled:opacity-50"
                >
                  {isSubmitting ? 'Saving...' : 'Apply Changes'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}

