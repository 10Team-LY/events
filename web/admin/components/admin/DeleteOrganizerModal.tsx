'use client';

import React, { useState } from 'react';
import { AlertTriangle, Trash2, X, Loader2, ShieldAlert } from 'lucide-react';
import { ClientTenant } from '@/lib/types';
import { apiFetch } from '@/lib/api';

interface DeleteOrganizerModalProps {
  tenant: ClientTenant | null;
  isOpen: boolean;
  onClose: () => void;
  onDeleted: () => void;
}

export function DeleteOrganizerModal({
  tenant,
  isOpen,
  onClose,
  onDeleted,
}: DeleteOrganizerModalProps) {
  const [confirmInput, setConfirmInput] = useState('');
  const [isDeleting, setIsDeleting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  if (!isOpen || !tenant) return null;

  const isConfirmed = confirmInput.trim() === tenant.schema_name;

  const handleDelete = async () => {
    if (!isConfirmed) return;
    setIsDeleting(true);
    setError(null);

    try {
      await apiFetch(`/public/tenants/${tenant.slug}/`, {
        method: 'DELETE',
      });
      onDeleted();
      onClose();
      setConfirmInput('');
    } catch (err: any) {
      setError(err.message || 'Failed to delete organizer and drop schema.');
    } finally {
      setIsDeleting(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/70 backdrop-blur-sm animate-in fade-in duration-150">
      <div className="w-full max-w-lg bg-white dark:bg-charcoal-850 rounded-2xl border border-rose-200 dark:border-rose-900/60 shadow-2xl p-6 sm:p-8 space-y-6">
        {/* Header */}
        <div className="flex items-start justify-between">
          <div className="flex items-center gap-3">
            <div className="p-3 rounded-2xl bg-rose-50 dark:bg-rose-950/60 text-rose-600 dark:text-rose-400 border border-rose-200 dark:border-rose-900/50">
              <AlertTriangle className="w-6 h-6" />
            </div>
            <div>
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Cascade Delete Organizer
              </h3>
              <p className="text-xs text-rose-600 dark:text-rose-400 font-medium mt-0.5">
                Irreversible PostgreSQL Schema Drop
              </p>
            </div>
          </div>
          <button
            onClick={onClose}
            className="p-1.5 rounded-lg text-gray-400 hover:text-gray-600 dark:hover:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Warning text */}
        <div className="bg-rose-50/70 dark:bg-rose-950/30 border border-rose-200/60 dark:border-rose-900/40 rounded-xl p-4 space-y-2 text-xs text-gray-700 dark:text-charcoal-200 leading-relaxed">
          <p className="font-semibold text-rose-800 dark:text-rose-300 flex items-center gap-1.5">
            <ShieldAlert className="w-4 h-4 shrink-0 text-rose-600" />
            Warning: Complete Cascade Destruction
          </p>
          <p>
            You are about to delete organizer <strong className="text-gray-900 dark:text-charcoal-100">{tenant.name || tenant.schema_name}</strong>.
            This action will execute <code className="px-1.5 py-0.5 rounded bg-white dark:bg-charcoal-800 font-mono text-rose-600 dark:text-rose-400 font-semibold">DROP SCHEMA "{tenant.schema_name}" CASCADE</code> in PostgreSQL.
          </p>
          <ul className="list-disc list-inside space-y-1 text-gray-600 dark:text-charcoal-300 pt-1">
            <li>All Events, Tables & Venues will be deleted.</li>
            <li>All Guests, QR check-in tokens & RSVPs will be erased.</li>
            <li>All Staff accounts & user directories will be removed.</li>
          </ul>
        </div>

        {error && (
          <div className="p-3 rounded-xl bg-rose-100 dark:bg-rose-950/80 text-rose-800 dark:text-rose-300 text-xs font-medium">
            {error}
          </div>
        )}

        {/* Confirmation Input */}
        <div className="space-y-2">
          <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200">
            To confirm, type <span className="font-mono font-bold text-gray-900 dark:text-charcoal-100 select-all">{tenant.schema_name}</span> below:
          </label>
          <input
            type="text"
            value={confirmInput}
            onChange={(e) => setConfirmInput(e.target.value)}
            placeholder={tenant.schema_name}
            className="w-full px-3.5 py-2.5 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-sm font-mono text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-rose-500/30 focus:border-rose-500 transition-all"
          />
        </div>

        {/* Actions */}
        <div className="flex items-center justify-end gap-3 pt-3 border-t border-gray-100 dark:border-charcoal-700">
          <button
            type="button"
            onClick={onClose}
            disabled={isDeleting}
            className="px-4 py-2.5 rounded-xl text-xs font-semibold text-gray-600 dark:text-charcoal-200 hover:bg-gray-100 dark:hover:bg-charcoal-800 transition-colors"
          >
            Cancel
          </button>
          <button
            type="button"
            onClick={handleDelete}
            disabled={!isConfirmed || isDeleting}
            className="flex items-center gap-2 px-5 py-2.5 rounded-xl bg-rose-600 hover:bg-rose-700 text-white font-semibold text-xs shadow-md shadow-rose-600/20 disabled:opacity-40 disabled:cursor-not-allowed transition-all"
          >
            {isDeleting ? (
              <Loader2 className="w-3.5 h-3.5 animate-spin" />
            ) : (
              <Trash2 className="w-3.5 h-3.5" />
            )}
            <span>{isDeleting ? 'Dropping Schema...' : 'Drop Schema & Delete Everything'}</span>
          </button>
        </div>
      </div>
    </div>
  );
}

