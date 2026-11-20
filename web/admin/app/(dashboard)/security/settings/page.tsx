'use client';

import React, { useEffect, useState } from 'react';
import { 
  Settings, 
  ShieldAlert, 
  CheckCircle2, 
  AlertCircle, 
  Save, 
  RefreshCw, 
  Sliders,
  Mail,
  Bell
} from 'lucide-react';
import { apiFetch } from '@/lib/api';
import { PlatformSettingsData } from '@/lib/types';

export default function AdminPlatformSettingsPage() {
  const [settings, setSettings] = useState<PlatformSettingsData | null>(null);
  const [maintenanceMode, setMaintenanceMode] = useState(false);
  const [allowSignups, setAllowSignups] = useState(true);
  const [trialDays, setTrialDays] = useState(14);
  const [announcement, setAnnouncement] = useState('');
  const [supportEmail, setSupportEmail] = useState('');

  const [isLoading, setIsLoading] = useState(true);
  const [isSaving, setIsSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  const fetchSettings = async () => {
    try {
      setError(null);
      const res = await apiFetch<PlatformSettingsData>('/public/admin/settings/');
      setSettings(res);
      setMaintenanceMode(res.maintenance_mode);
      setAllowSignups(res.allow_signups);
      setTrialDays(res.default_trial_days);
      setAnnouncement(res.announcement_banner || '');
      setSupportEmail(res.support_email || '');
    } catch (err: any) {
      setError(err.message || 'Failed to load platform settings.');
    } finally {
      setIsLoading(false);
    }
  };

  useEffect(() => {
    fetchSettings();
  }, []);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      setIsSaving(true);
      setError(null);
      const updated = await apiFetch<PlatformSettingsData>('/public/admin/settings/', {
        method: 'PATCH',
        body: JSON.stringify({
          maintenance_mode: maintenanceMode,
          allow_signups: allowSignups,
          default_trial_days: trialDays,
          announcement_banner: announcement,
          support_email: supportEmail,
        }),
      });
      setSettings(updated);
      setSuccessMsg('Platform configuration updated successfully.');
      setTimeout(() => setSuccessMsg(null), 4000);
    } catch (err: any) {
      setError(err.message || 'Failed to update platform settings.');
    } finally {
      setIsSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-4xl">
      {/* Header */}
      <div>
        <h1 className="text-2xl font-extrabold text-gray-900 dark:text-charcoal-100 tracking-tight">
          Platform Configuration & Operational Controls
        </h1>
        <p className="text-sm text-gray-500 dark:text-charcoal-300 mt-1">
          Global platform feature flags, maintenance mode lockdowns, and self-service signup controls
        </p>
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

      <form onSubmit={handleSave} className="space-y-6">
        {/* Maintenance Mode Card */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
          <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
            <div className="flex items-center gap-3">
              <div className="p-2.5 rounded-xl bg-rose-50 dark:bg-rose-900/40 text-rose-600 dark:text-rose-400">
                <ShieldAlert className="w-5 h-5" />
              </div>
              <div>
                <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                  Platform Maintenance Mode
                </h3>
                <p className="text-xs text-gray-500 dark:text-charcoal-300">
                  When enabled, all non-admin API requests return 503 Service Unavailable
                </p>
              </div>
            </div>

            <label className="relative inline-flex items-center cursor-pointer">
              <input
                type="checkbox"
                checked={maintenanceMode}
                onChange={(e) => setMaintenanceMode(e.target.checked)}
                className="sr-only peer"
              />
              <div className="w-11 h-6 bg-gray-200 peer-focus:outline-none rounded-full peer dark:bg-charcoal-700 peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-rose-600"></div>
            </label>
          </div>

          {maintenanceMode && (
            <div className="p-3.5 rounded-xl bg-rose-50/80 dark:bg-rose-950/30 border border-rose-200 dark:border-rose-900/50 text-xs text-rose-700 dark:text-rose-400 flex items-center gap-2">
              <AlertCircle className="w-4 h-4 shrink-0" />
              <span>
                WARNING: Platform is in Maintenance Mode! Client organizers and mobile check-in apps will be locked out until disabled.
              </span>
            </div>
          )}
        </div>

        {/* Signup & Trial Controls */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
          <div className="flex items-center justify-between pb-3 border-b border-gray-100 dark:border-charcoal-700">
            <div>
              <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
                Organizer Self-Registration
              </h3>
              <p className="text-xs text-gray-500 dark:text-charcoal-300">
                Allow new organizers to sign up via public signup endpoint
              </p>
            </div>

            <label className="relative inline-flex items-center cursor-pointer">
              <input
                type="checkbox"
                checked={allowSignups}
                onChange={(e) => setAllowSignups(e.target.checked)}
                className="sr-only peer"
              />
              <div className="w-11 h-6 bg-gray-200 peer-focus:outline-none rounded-full peer dark:bg-charcoal-700 peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-gray-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all peer-checked:bg-brand-600"></div>
            </label>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
            <div>
              <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                Default Free Trial Duration (Days)
              </label>
              <input
                type="number"
                min="0"
                max="90"
                value={trialDays}
                onChange={(e) => setTrialDays(Number(e.target.value))}
                className="w-full px-3.5 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs font-mono font-bold text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-gray-700 dark:text-charcoal-200 mb-1">
                Support & Contact Email
              </label>
              <input
                type="email"
                value={supportEmail}
                onChange={(e) => setSupportEmail(e.target.value)}
                placeholder="support@guestflow.io"
                className="w-full px-3.5 py-2 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30"
              />
            </div>
          </div>
        </div>

        {/* Global Announcement Banner */}
        <div className="bg-white dark:bg-charcoal-850 border border-gray-200 dark:border-charcoal-700 rounded-2xl p-6 shadow-sm space-y-4">
          <div>
            <h3 className="text-base font-bold text-gray-900 dark:text-charcoal-100">
              Platform Announcement Banner
            </h3>
            <p className="text-xs text-gray-500 dark:text-charcoal-300">
              Broadcast message shown across all organizer workspaces and mobile apps
            </p>
          </div>

          <textarea
            value={announcement}
            onChange={(e) => setAnnouncement(e.target.value)}
            placeholder="e.g. Scheduled system upgrade this Friday at 02:00 AM UTC..."
            rows={3}
            className="w-full p-3 rounded-xl bg-gray-50 dark:bg-charcoal-800 border border-gray-200 dark:border-charcoal-700 text-xs text-gray-900 dark:text-charcoal-100 focus:outline-none focus:ring-2 focus:ring-brand-500/30"
          />
        </div>

        {/* Submit */}
        <div className="flex justify-end">
          <button
            type="submit"
            disabled={isSaving}
            className="flex items-center gap-2 px-6 py-2.5 rounded-xl bg-brand-600 hover:bg-brand-700 text-white text-xs font-bold shadow-md shadow-brand-500/20 transition-all disabled:opacity-50"
          >
            <Save className="w-4 h-4" />
            <span>{isSaving ? 'Saving Configuration...' : 'Save Changes'}</span>
          </button>
        </div>
      </form>
    </div>
  );
}

