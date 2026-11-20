'use client';

import React, { useEffect, useState } from 'react';
import { 
  Receipt, 
  Search, 
  Filter, 
  RefreshCw, 
  CheckCircle2, 
  XCircle, 
  AlertCircle, 
  Eye, 
  ExternalLink,
  X
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { PaymentItem } from '@/lib/types';
import { formatDate } from '@/lib/utils';

export default function AdminPaymentsPage() {
  const [payments, setPayments] = useState<PaymentItem[]>([]);
  const [statusFilter, setStatusFilter] = useState<'all' | 'pending' | 'approved' | 'rejected'>('all');
  const [isLoading, setIsLoading] = useState(true);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  // Review Modal
  const [reviewPayment, setReviewPayment] = useState<PaymentItem | null>(null);
  const [adminNotes, setAdminNotes] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);

  const fetchPayments = async () => {
    try {
      setError(null);
      let endpoint = '/public/admin/payments/';
      if (statusFilter !== 'all') {
        endpoint += `?status=${statusFilter}`;
      }
      const res = await apiFetch<{ results: PaymentItem[] } | PaymentItem[]>(endpoint);
      const list = Array.isArray(res) ? res : (res.results || []);
      setPayments(list);
    } catch (err: any) {
      setError(err.message || 'Failed to fetch payment requests.');
    } finally {
      setIsLoading(false);
      setIsRefreshing(false);
    }
  };

  useEffect(() => {
    fetchPayments();
  }, [statusFilter]);

  const handleRefresh = () => {
    setIsRefreshing(true);
    fetchPayments();
  };

  const handleProcessPayment = async (action: 'approve' | 'reject') => {
    if (!reviewPayment) return;
    if (action === 'reject' && !adminNotes.trim()) {
      setError('Please provide a rejection reason in admin notes.');
      return;
    }

    try {
      setIsSubmitting(true);
      setError(null);
      await apiFetch('/public/admin/payments/', {
        method: 'PATCH',
        body: JSON.stringify({
          payment_id: reviewPayment.id,
          action,
          admin_notes: adminNotes,
        }),
      });

      setSuccessMsg(`Payment #${reviewPayment.id} has been marked as ${action}d.`);
      setReviewPayment(null);
      setAdminNotes('');
      fetchPayments();
      setTimeout(() => setSuccessMsg(null), 4000);
    } catch (err: any) {
      setError(err.message || `Failed to ${action} payment.`);
    } finally {
      setIsSubmitting(false);
    }
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
            Bank Transfer Payment Requests
          </h1>
          <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
            Review submitted organizer wire transfers, inspect receipt proofs, and approve subscription renewals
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

      {/* Filter Tabs */}
      <div className="flex items-center gap-1 bg-white dark:bg-charcoal-850 p-1.5 rounded-2xl border border-gray-200 dark:border-charcoal-700 text-xs font-medium w-fit">
        {(['all', 'pending', 'approved', 'rejected'] as const).map((filter) => (
          <button
            key={filter}
            onClick={() => setStatusFilter(filter)}
            className={`px-4 py-1.5 rounded-xl capitalize transition-colors ${
              statusFilter === filter
                ? 'bg-brand-600 text-white font-semibold shadow-xs'
                : 'text-gray-500 dark:text-charcoal-300 hover:text-gray-900 dark:hover:text-charcoal-100'
            }`}
          >
            {filter}
          </button>
        ))}
      </div>

      {/* Payments Table */}
      <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead>
              <tr className="border-b border-gray-100 dark:border-charcoal-700 bg-gray-50/50 dark:bg-charcoal-800/30 text-[11px] font-semibold text-gray-500 dark:text-charcoal-300 uppercase tracking-wider">
                <th className="py-3 px-6">Payment ID</th>
                <th className="py-3 px-6">Organizer & Plan</th>
                <th className="py-3 px-6">Amount</th>
                <th className="py-3 px-6">Reference No</th>
                <th className="py-3 px-6">Status</th>
                <th className="py-3 px-6">Submitted On</th>
                <th className="py-3 px-6 text-right">Review Action</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-gray-100 dark:divide-charcoal-700 text-xs text-gray-700 dark:text-charcoal-200">
              {isLoading ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    Loading payment records...
                  </td>
                </tr>
              ) : payments.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-12 text-center text-gray-400">
                    No payment requests found for the selected status.
                  </td>
                </tr>
              ) : (
                payments.map((p) => (
                  <tr key={p.id} className="hover:bg-gray-50/60 dark:hover:bg-charcoal-800/40 transition-colors">
                    <td className="py-4 px-6 font-mono font-bold text-gray-900 dark:text-charcoal-100">
                      #{p.id}
                    </td>

                    <td className="py-4 px-6">
                      <div className="flex flex-col">
                        <span className="font-semibold text-gray-900 dark:text-charcoal-100">{p.tenant_name}</span>
                        <span className="text-[11px] text-brand-600 dark:text-brand-400 font-medium">{p.plan_name}</span>
                      </div>
                    </td>

                    <td className="py-4 px-6 font-mono font-bold text-gray-900 dark:text-charcoal-100">
                      {p.currency} {p.amount}
                    </td>

                    <td className="py-4 px-6 font-mono text-gray-500 dark:text-charcoal-300">
                      {p.reference_number || '—'}
                    </td>

                    <td className="py-4 px-6">
                      <span
                        className={`inline-flex items-center px-2.5 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider ${
                          p.status === 'approved'
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400 border border-emerald-200/50'
                            : p.status === 'rejected'
                            ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border border-rose-200/50'
                            : 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 border border-amber-200/50'
                        }`}
                      >
                        {p.status}
                      </span>
                    </td>

                    <td className="py-4 px-6 text-gray-500 dark:text-charcoal-300">
                      {p.submitted_at ? formatDate(p.submitted_at) : '—'}
                    </td>

                    <td className="py-4 px-6 text-right">
                      <button
                        onClick={() => {
                          setReviewPayment(p);
                          setAdminNotes(p.admin_notes || '');
                        }}
                        className="px-3 py-1.5 rounded-xl bg-gray-100 dark:bg-charcoal-800 hover:bg-gray-200 dark:hover:bg-charcoal-700 text-gray-900 dark:text-charcoal-100 text-xs font-semibold transition-colors"
                      >
                        {p.status === 'pending' ? 'Review Receipt' : 'View Details'}
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Review Modal */}
      {reviewPayment && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm animate-in fade-in duration-150">
          <div className="w-full max-w-lg bg-white dark:bg-charcoal-850 rounded-2xl border border-gray-200 dark:border-charcoal-700 shadow-2xl p-6 space-y-5">
            <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Review Payment Proof #{reviewPayment.id}
              </h3>
              <button
                onClick={() => setReviewPayment(null)}
                className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <div className="space-y-4 text-xs">
              <div className="grid grid-cols-2 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Organizer</span>
                  <p className="font-bold text-gray-900 dark:text-charcoal-100 mt-1">{reviewPayment.tenant_name}</p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Requested Plan</span>
                  <p className="font-bold text-brand-600 dark:text-brand-400 mt-1">{reviewPayment.plan_name}</p>
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Amount</span>
                  <p className="font-mono font-bold text-gray-900 dark:text-charcoal-100 mt-1">
                    {reviewPayment.currency} {reviewPayment.amount}
                  </p>
                </div>
                <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700">
                  <span className="text-gray-400 font-medium">Reference Number</span>
                  <p className="font-mono font-bold text-gray-900 dark:text-charcoal-100 mt-1">
                    {reviewPayment.reference_number || 'None'}
                  </p>
                </div>
              </div>

              {/* Receipt Preview Link */}
              <div className="p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-100 dark:border-charcoal-700 flex items-center justify-between">
                <div>
                  <span className="text-gray-400 font-medium">Uploaded Receipt Proof</span>
                  <p className="text-[11px] text-gray-500 mt-0.5 truncate max-w-[280px]">
                    {reviewPayment.receipt_url || 'No receipt URL provided'}
                  </p>
                </div>
                {reviewPayment.receipt_url && (
                  <a
                    href={reviewPayment.receipt_url}
                    target="_blank"
                    rel="noreferrer"
                    className="flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-white dark:bg-charcoal-700 border border-gray-200 dark:border-charcoal-600 text-brand-600 dark:text-brand-300 font-semibold"
                  >
                    <span>Inspect</span>
                    <ExternalLink className="w-3.5 h-3.5" />
                  </a>
                )}
              </div>

              {/* Admin Notes */}
              <div>
                <label className="block text-gray-700 dark:text-charcoal-200 font-medium mb-1">
                  Admin Review Notes (Required for rejection)
                </label>
                <textarea
                  value={adminNotes}
                  onChange={(e) => setAdminNotes(e.target.value)}
                  placeholder="e.g. Bank wire confirmed in Al Rajhi account..."
                  rows={3}
                  className="w-full p-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30"
                />
              </div>
            </div>

            <div className="pt-3 border-t border-gray-100 dark:border-charcoal-700 flex items-center justify-between">
              <button
                type="button"
                onClick={() => setReviewPayment(null)}
                className="px-4 py-2 rounded-xl bg-gray-100 dark:bg-charcoal-800 text-gray-700 dark:text-charcoal-200 font-semibold text-xs"
              >
                Close
              </button>

              {reviewPayment.status === 'pending' && (
                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    disabled={isSubmitting}
                    onClick={() => handleProcessPayment('reject')}
                    className="flex items-center gap-1 px-4 py-2 rounded-xl bg-rose-50 text-rose-700 hover:bg-rose-100 dark:bg-rose-950/40 dark:text-rose-400 font-semibold text-xs transition-colors disabled:opacity-50"
                  >
                    <XCircle className="w-3.5 h-3.5" />
                    <span>Reject</span>
                  </button>
                  <button
                    type="button"
                    disabled={isSubmitting}
                    onClick={() => handleProcessPayment('approve')}
                    className="flex items-center gap-1 px-4 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white font-semibold text-xs shadow-md shadow-emerald-600/20 transition-colors disabled:opacity-50"
                  >
                    <CheckCircle2 className="w-3.5 h-3.5" />
                    <span>Approve & Activate</span>
                  </button>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

